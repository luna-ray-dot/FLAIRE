# Flaire Firebase Configuration

This document provides comprehensive information about the Firebase configuration for the Flaire AI Study Platform.

## Overview

Flaire uses Firebase as its backend infrastructure, providing:
- **Authentication**: User management and security
- **Firestore**: NoSQL database for app data
- **Storage**: File storage for documents and media
- **Realtime Database**: Real-time features like battles and chat
- **Cloud Functions**: Server-side logic and AI processing
- **Cloud Messaging**: Push notifications
- **Analytics**: User behavior tracking

## Project Structure

```
flaire/
├── firebase.json                 # Firebase project configuration
├── firestore.rules              # Firestore security rules
├── storage.rules                # Storage security rules
├── database.rules.json          # Realtime Database rules
├── functions/                   # Cloud Functions
│   ├── index.js                 # Main functions file
│   ├── package.json             # Functions dependencies
│   └── .gitignore               # Functions gitignore
├── deploy.sh                    # Deployment script
├── environment.example          # Environment variables template
└── FIREBASE_SETUP.md           # Setup guide
```

## Security Rules

### Firestore Rules
- **Users**: Users can only read/write their own data
- **Documents**: Private by default, public if explicitly set
- **Battles**: Public battles are readable, participants can write
- **Groups**: Members can read, admins can write
- **Analytics**: Admin-only access

### Storage Rules
- **User files**: Users can only access their own files
- **Size limits**: Different limits for different file types
- **Content validation**: File type and size validation
- **Group attachments**: Members can upload/download

### Realtime Database Rules
- **Presence**: Users can update their own presence
- **Battles**: Real-time battle data with participant validation
- **Notifications**: User-specific notification access
- **System data**: Admin-only access

## Cloud Functions

### Authentication Functions
- `createUserProfile`: Creates user profile on signup
- `updateUserLastLogin`: Updates last login timestamp

### Document Processing
- `processDocument`: Processes uploaded documents with OCR/AI
- `generateFlashcardsFromDocument`: Creates flashcards from documents

### Battle System
- `createBattle`: Creates new battles
- `joinBattle`: Handles battle participation
- `startBattle`: Initiates battle sessions
- `endBattle`: Finalizes battle results

### Notifications
- `sendNotification`: Sends push notifications
- `scheduleNotification`: Schedules delayed notifications
- `sendBatchNotifications`: Sends multiple notifications

### Analytics
- `trackEvent`: Tracks user events
- `updateUserStats`: Updates user statistics
- `generateReport`: Creates analytics reports

### AI Integration
- `generateAITutorResponse`: AI tutor responses
- `processDocumentWithAI`: AI document processing
- `generateStudyPlan`: AI study plan generation

## Environment Configuration

### Required Variables
```bash
# Firebase Configuration
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_API_KEY=your-api-key
FIREBASE_AUTH_DOMAIN=your-project-id.firebaseapp.com
FIREBASE_STORAGE_BUCKET=your-project-id.appspot.com
FIREBASE_MESSAGING_SENDER_ID=your-sender-id
FIREBASE_APP_ID=your-app-id

# OpenAI Configuration
OPENAI_API_KEY=your-openai-api-key
```

### Optional Variables
```bash
# Google Services
GOOGLE_MAPS_API_KEY=your-google-maps-key
GOOGLE_SIGN_IN_CLIENT_ID=your-google-signin-client-id

# Analytics
SENTRY_DSN=your-sentry-dsn
MIXPANEL_TOKEN=your-mixpanel-token
```

## Deployment

### Prerequisites
1. Firebase CLI installed (`npm install -g firebase-tools`)
2. Node.js 18+ installed
3. Flutter SDK installed
4. Firebase project created

### Quick Deployment
```bash
# Make deployment script executable
chmod +x deploy.sh

# Deploy everything
./deploy.sh

# Deploy specific components
./deploy.sh --skip-tests --skip-build
```

### Manual Deployment
```bash
# Deploy security rules
firebase deploy --only firestore:rules
firebase deploy --only storage
firebase deploy --only database

# Deploy Cloud Functions
cd functions
npm install
firebase deploy --only functions

# Deploy hosting (if enabled)
firebase deploy --only hosting
```

## Database Schema

### Collections Overview
- `users`: User profiles and preferences
- `documents`: Uploaded study materials
- `flashcards`: Generated flashcards
- `study_sessions`: Study session records
- `battles`: Battle instances
- `groups`: Study groups
- `notifications`: User notifications
- `analytics`: Usage analytics
- `user_progress`: Learning progress
- `adaptive_learning`: AI learning data

### Key Relationships
- Users → Documents (1:many)
- Documents → Flashcards (1:many)
- Users → Study Sessions (1:many)
- Users → Battles (many:many)
- Groups → Messages (1:many)
- Users → Notifications (1:many)

## Performance Optimization

### Firestore
- Use composite indexes for complex queries
- Implement pagination for large datasets
- Cache frequently accessed data
- Use offline persistence

### Storage
- Compress images before upload
- Generate thumbnails for images
- Implement progressive loading
- Use CDN for static assets

### Cloud Functions
- Optimize function execution time
- Use appropriate memory allocation
- Implement proper error handling
- Monitor function performance

## Monitoring and Alerts

### Firebase Console
- Monitor usage and performance
- Set up billing alerts
- Review security rules
- Check function logs

### Custom Monitoring
- Set up error tracking (Sentry)
- Monitor API usage
- Track user engagement
- Monitor system performance

## Security Best Practices

### Authentication
- Enable multi-factor authentication
- Implement proper session management
- Use secure password policies
- Regular security audits

### Data Protection
- Encrypt sensitive data
- Implement proper access controls
- Regular backup procedures
- GDPR compliance

### API Security
- Rate limiting
- Input validation
- Secure API endpoints
- Regular security updates

## Troubleshooting

### Common Issues
1. **Build errors**: Check Firebase configuration
2. **Permission denied**: Verify security rules
3. **Function timeouts**: Optimize function code
4. **Storage errors**: Check file size limits

### Debug Steps
1. Check Firebase Console logs
2. Enable debug logging
3. Verify network connectivity
4. Check device requirements

## Cost Management

### Optimization Strategies
- Use Firestore composite indexes efficiently
- Implement proper caching
- Monitor storage usage
- Optimize Cloud Functions

### Billing Alerts
- Set up usage alerts
- Monitor daily costs
- Implement cost controls
- Regular cost reviews

## Support and Resources

### Documentation
- [Firebase Documentation](https://firebase.google.com/docs)
- [FlutterFire Documentation](https://firebase.flutter.dev/)
- [Cloud Functions Documentation](https://firebase.google.com/docs/functions)

### Community
- [Firebase Community](https://firebase.google.com/community)
- [Flutter Community](https://flutter.dev/community)
- [Stack Overflow](https://stackoverflow.com/questions/tagged/firebase)

### Professional Support
- [Firebase Support](https://firebase.google.com/support)
- [Google Cloud Support](https://cloud.google.com/support)
- [Flutter Support](https://flutter.dev/support)

## Version History

### v1.0.0 (Current)
- Initial Firebase configuration
- Basic security rules
- Core Cloud Functions
- Authentication system
- Document processing
- Battle system
- Notification system

### Future Versions
- Advanced AI integration
- Enhanced security features
- Performance optimizations
- Additional Cloud Functions
- Advanced analytics

## Contributing

### Development Setup
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

### Code Standards
- Follow Firebase best practices
- Write comprehensive tests
- Document your code
- Follow security guidelines

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contact

For questions or support, please contact:
- Email: support@flaire.com
- GitHub: [Flaire Repository](https://github.com/flaire/flaire)
- Documentation: [Flaire Docs](https://docs.flaire.com)

