# ⚡ QUICK START: Marketplace Buyer Protection

## 🎯 5-Minute Integration Guide

### 1. Enable Escrow Purchase (Instead of Direct Purchase)

**OLD CODE** (Direct purchase - no protection):
```dart
await marketplaceService.unlockNote(
  noteId: noteId,
  userId: currentUserId,
);
```

**NEW CODE** (With 7-day escrow):
```dart
final escrowId = await marketplaceService.purchaseWithEscrow(
  buyerId: currentUserId,
  itemId: noteId,
  price: item.priceLP,
  itemType: MarketplaceItemType.note,
);

// Show success message
showSnackBar('Purchase successful! You have 7 days to review.');
```

---

### 2. Add "Confirm Purchase" Button (Optional Early Release)

```dart
// In purchase details screen
ElevatedButton(
  child: Text('Confirm Purchase'),
  onPressed: () async {
    await marketplaceService.confirmPurchase(
      escrowId,
      currentUserId,
    );
    showSnackBar('Thanks! Funds released to seller.');
  },
)
```

---

### 3. Add "Request Refund" Button (Within 7 Days)

```dart
// In purchase history item
if (purchase['canRefund'] == true) {
  TextButton(
    child: Text('Request Refund'),
    onPressed: () async {
      final reason = await showRefundDialog(); // Your custom dialog
      
      final refundId = await marketplaceService.requestRefund(
        escrowId: purchase['escrowId'],
        buyerId: currentUserId,
        reason: reason,
      );
      
      showSnackBar('Refund requested. Admin will review.');
    },
  )
}
```

---

### 4. Show Price Warning (When Publishing)

```dart
// In publish note screen, before submitting
final validation = await marketplaceService.validatePrice(
  proposedPrice: priceController.value,
  pageCount: pdfPageCount,
  qualityScore: 0.8, // From your quality check
  subject: selectedSubject,
  itemType: MarketplaceItemType.note,
);

if (!validation['isReasonable']) {
  // Show warning dialog
  final confirmed = await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Price Warning'),
      content: Text(
        '${validation['reason']}\n\n'
        'Market average: ${validation['averagePrice']} LP\n'
        'Your price: ${validation['proposedPrice']} LP\n\n'
        'Continue anyway?'
      ),
      actions: [
        TextButton(child: Text('Change Price'), onPressed: () => Navigator.pop(context, false)),
        TextButton(child: Text('Continue'), onPressed: () => Navigator.pop(context, true)),
      ],
    ),
  );
  
  if (!confirmed) return; // Let them edit price
}

// Proceed with publishing...
```

---

### 5. Display Purchase History

```dart
// Purchase history screen
FutureBuilder<List<Map<String, dynamic>>>(
  future: marketplaceService.getPurchaseHistory(
    buyerId: currentUserId,
    limit: 20,
  ),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    
    final purchases = snapshot.data!;
    
    return ListView.builder(
      itemCount: purchases.length,
      itemBuilder: (context, index) {
        final purchase = purchases[index];
        final item = purchase['item'];
        
        return ListTile(
          leading: Icon(_getItemIcon(purchase['itemType'])),
          title: Text(item['title']),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status: ${_formatStatus(purchase['status'])}'),
              if (purchase['escrowStatus'] == 'held')
                Text('⏳ Escrow active (7-day review)', style: TextStyle(color: Colors.orange)),
              if (purchase['escrowStatus'] == 'released')
                Text('✅ Confirmed', style: TextStyle(color: Colors.green)),
            ],
          ),
          trailing: purchase['canRefund']
            ? OutlinedButton(
                child: Text('Refund'),
                onPressed: () => _requestRefund(purchase),
              )
            : purchase['status'] == 'temporary'
              ? OutlinedButton(
                  child: Text('Confirm'),
                  onPressed: () => _confirmPurchase(purchase),
                )
              : null,
        );
      },
    );
  },
)
```

---

### 6. Display Seller Analytics

```dart
// Seller dashboard screen
FutureBuilder<Map<String, dynamic>>(
  future: marketplaceService.getSellerAnalytics(currentUserId),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    
    final analytics = snapshot.data!;
    
    return Column(
      children: [
        _StatCard(
          title: 'Total Sales',
          value: '${analytics['totalSales']}',
          icon: Icons.shopping_cart,
        ),
        _StatCard(
          title: 'Revenue',
          value: '${analytics['totalRevenue']} LP',
          icon: Icons.attach_money,
          subtitle: 'Released from escrow',
        ),
        _StatCard(
          title: 'Pending Escrow',
          value: '${analytics['pendingEscrow']} LP',
          icon: Icons.hourglass_empty,
          subtitle: 'In buyer review period',
        ),
        _StatCard(
          title: 'Active Listings',
          value: '${analytics['activeListings']}',
          icon: Icons.inventory,
        ),
        _StatCard(
          title: 'Avg Sale Price',
          value: '${analytics['averageSalePrice'].toStringAsFixed(0)} LP',
          icon: Icons.trending_up,
        ),
        
        // Sales breakdown
        if (analytics['salesByType'] != null)
          _SalesBreakdownChart(
            data: analytics['salesByType'] as Map<String, int>,
          ),
      ],
    );
  },
)
```

---

### 7. Admin: Review Plagiarism Flags

```dart
// Admin dashboard - plagiarism review screen
FutureBuilder<List<Map<String, dynamic>>>(
  future: marketplaceService.getPendingPlagiarismFlags(limit: 50),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    
    final flags = snapshot.data!;
    
    return ListView.builder(
      itemCount: flags.length,
      itemBuilder: (context, index) {
        final flag = flags[index];
        
        return Card(
          child: ListTile(
            title: Text('Similarity: ${(flag['similarityScore'] * 100).toStringAsFixed(0)}%'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Suspected: ${flag['suspectedItemId']}'),
                Text('Original: ${flag['originalItemId']}'),
                Text('Method: ${flag['detectionMethod']}'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.visibility),
                  onPressed: () => _viewBothItems(flag),
                ),
                IconButton(
                  icon: Icon(Icons.check, color: Colors.green),
                  onPressed: () => _reviewFlag(flag['id'], 'no_action'),
                ),
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _reviewFlag(flag['id'], 'remove_suspected'),
                ),
              ],
            ),
          ),
        );
      },
    );
  },
)

// Review action
Future<void> _reviewFlag(String flagId, String action) async {
  await marketplaceService.reviewPlagiarismFlag(
    flagId: flagId,
    action: action,
    reviewerId: currentAdminId,
    note: 'Reviewed manually',
  );
  setState(() {}); // Refresh list
}
```

---

### 8. Admin: Review Refund Requests

```dart
// Admin dashboard - refund requests screen
FutureBuilder<QuerySnapshot>(
  future: FirebaseFirestore.instance
      .collection('refund_requests')
      .where('status', isEqualTo: 'pending')
      .orderBy('createdAt', descending: true)
      .get(),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    
    final requests = snapshot.data!.docs;
    
    return ListView.builder(
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index].data() as Map<String, dynamic>;
        
        return Card(
          child: ListTile(
            title: Text('Refund Request'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Buyer: ${request['buyerId']}'),
                Text('Reason: ${request['reason']}'),
                if (request['evidence'] != null)
                  Text('Evidence: ${request['evidence']}'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  child: Text('Approve'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: () => _processRefund(requests[index].id, true),
                ),
                SizedBox(width: 8),
                OutlinedButton(
                  child: Text('Deny'),
                  onPressed: () => _processRefund(requests[index].id, false),
                ),
              ],
            ),
          ),
        );
      },
    );
  },
)

// Process refund
Future<void> _processRefund(String refundId, bool approved) async {
  await marketplaceService.processRefund(
    refundId: refundId,
    approved: approved,
    adminNote: approved ? 'Refund approved' : 'Refund denied',
  );
  setState(() {}); // Refresh list
}
```

---

## 🔥 Must-Do After Integration

### 1. Deploy Cloud Function (Auto-Release Escrow)
```javascript
// functions/index.js
const functions = require('firebase-functions');
const admin = require('firebase-admin');

exports.autoReleaseEscrow = functions.pubsub
  .schedule('every 1 hours')
  .onRun(async (context) => {
    const db = admin.firestore();
    const now = admin.firestore.Timestamp.now();
    
    const snapshot = await db.collection('escrow_transactions')
      .where('status', '==', 'held')
      .where('reviewPeriodEnds', '<=', now)
      .get();
    
    for (const doc of snapshot.docs) {
      await releaseEscrow(doc.id);
    }
  });

async function releaseEscrow(escrowId) {
  // Implementation in Cloud Function
  // Calls the same logic as _releaseEscrow in marketplace_service.dart
}
```

### 2. Create Firestore Indexes
Firebase Console → Firestore → Indexes → Add:
- `marketplace_items`: (subject, type, status, pageCount)
- `escrow_transactions`: (status, reviewPeriodEnds)
- `plagiarism_flags`: (status, createdAt)

### 3. Update Firestore Rules
```javascript
match /escrow_transactions/{escrowId} {
  allow read: if request.auth.uid == resource.data.buyerId;
  allow create: if request.auth.uid == request.resource.data.buyerId;
}

match /refund_requests/{refundId} {
  allow read: if request.auth.uid == resource.data.buyerId;
  allow create: if request.auth.uid == request.resource.data.buyerId;
}

match /plagiarism_flags/{flagId} {
  allow read, write: if get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true;
}
```

---

## ⚠️ Important Notes

1. **Escrow auto-release requires Cloud Functions** - Without this, escrows won't release after 7 days
2. **Plagiarism monitoring should run on item approval** - Trigger `monitorNewUpload()` when status changes to 'approved'
3. **Price validation is non-blocking** - It warns but doesn't prevent publishing
4. **Refund requests need admin review** - Build admin dashboard or auto-approve based on rules

---

## 🎯 Testing Checklist

- [ ] Purchase item with escrow
- [ ] Confirm purchase (early release)
- [ ] Request refund (within 7 days)
- [ ] Wait 7 days (auto-release test)
- [ ] Publish item with high price (see warning)
- [ ] Upload similar content (check plagiarism flag)
- [ ] View purchase history
- [ ] View seller analytics
- [ ] Admin: Review plagiarism flag
- [ ] Admin: Approve/deny refund

---

**Time to Integrate**: 30-60 minutes  
**Complexity**: Low (just UI changes)  
**Backend Ready**: ✅ Yes (all methods implemented)

🚀 **Start with step 1 (escrow purchase) and work your way down!**
