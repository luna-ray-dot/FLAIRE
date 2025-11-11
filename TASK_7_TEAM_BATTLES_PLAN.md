# Task 7: Team Battles Implementation Plan

## Overview

**Task**: Team Battles (2v2, 3v3, 4v4)  
**Priority**: High (P1.2 Enhanced Battle System)  
**Status**: Planning  
**Estimated Effort**: 2,000-2,500 lines, 10-12 hours  
**Complexity**: High (multiplayer coordination, real-time sync)

## Objectives

Enable collaborative team-based battles where 2-4 players can team up against another team in real-time quiz competitions. Players work together to answer questions, share scores, and coordinate strategy.

## Key Features

### 1. Team Formation
- Create custom teams (invite friends)
- Quick team matchmaking (auto-join with random players)
- Team size options: 2v2, 3v3, 4v4
- Team naming and customization
- Team roles (captain, member)

### 2. Team Matchmaking
- Queue system for team battles
- Skill-based team matching
- Wait for full teams before starting
- Team ready check system
- Team chat during lobby

### 3. Collaborative Gameplay
- Shared team score
- Individual contributions tracked
- Real-time answer submission from all team members
- Team consensus system (optional: vote on answers)
- Fastest correct answer counts for team
- Bonus points for team coordination

### 4. Team Communication
- In-game team chat
- Quick messages/emojis
- Strategy discussion in lobby
- Post-battle team review

### 5. Team Statistics
- Team win/loss records
- Individual contribution metrics
- Team chemistry scores
- Most valuable player (MVP) tracking
- Team performance trends

## Technical Architecture

### Data Models

#### Team Model
```dart
class BattleTeam {
  final String teamId;
  final String teamName;
  final String? teamIcon; // Optional emoji/icon
  final List<TeamMember> members;
  final String captainId;
  final DateTime createdAt;
  final TeamType type; // casual, ranked
  final TeamStatus status; // forming, ready, inBattle, disbanded
}

class TeamMember {
  final String userId;
  final String username;
  final String? avatarUrl;
  final TeamRole role; // captain, member
  final DateTime joinedAt;
  final bool isReady; // Ready check status
}

enum TeamRole { captain, member }
enum TeamStatus { forming, ready, inBattle, disbanded }
enum TeamType { casual, ranked }
```

#### Team Battle Model
```dart
class TeamBattle extends EnhancedBattle {
  final String homeTeamId;
  final String awayTeamId;
  final List<TeamBattleParticipant> participants; // Extended with teamId
  final Map<String, int> teamScores; // teamId -> score
  final Map<String, List<TeamAnswer>> teamAnswers; // questionId -> answers
  final TeamBattleStatistics? statistics;
}

class TeamBattleParticipant extends BattleParticipant {
  final String teamId;
  final int individualScore;
  final int contributionPoints; // Points contributed to team
  final bool isMVP; // Most valuable player
}

class TeamAnswer {
  final String userId;
  final String username;
  final String answer;
  final bool isCorrect;
  final int responseTime;
  final bool countedForTeam; // Was this the answer used for team score?
}

class TeamBattleStatistics {
  final Map<String, int> individualContributions; // userId -> points
  final Map<String, double> teamCoordination; // teamId -> coordination score
  final String? mvpUserId;
  final Map<String, int> fastestAnswers; // userId -> count
}
```

#### Team Queue Model
```dart
class TeamQueue {
  final String queueId;
  final BattleTeam team;
  final String subject;
  final Difficulty difficulty;
  final int teamSize; // 2, 3, or 4
  final DateTime queuedAt;
  final int estimatedWaitTime; // seconds
}
```

### Services

#### TeamService
```dart
class TeamService {
  // Team Management
  Future<BattleTeam> createTeam(String teamName, String captainId);
  Future<void> inviteToTeam(String teamId, String userId);
  Future<void> joinTeam(String teamId, String userId);
  Future<void> leaveTeam(String teamId, String userId);
  Future<void> disbandTeam(String teamId, String captainId);
  
  // Team Info
  Future<BattleTeam?> getTeam(String teamId);
  Future<List<BattleTeam>> getUserTeams(String userId);
  Future<void> updateTeamName(String teamId, String newName);
  Future<void> setTeamReady(String teamId, String userId, bool ready);
  
  // Team Validation
  bool isTeamFull(BattleTeam team, int requiredSize);
  bool areAllMembersReady(BattleTeam team);
  bool isUserInTeam(BattleTeam team, String userId);
}
```

#### TeamMatchmakingService
```dart
class TeamMatchmakingService {
  // Queue Management
  Future<TeamQueue> joinQueue(BattleTeam team, String subject, Difficulty difficulty);
  Future<void> leaveQueue(String queueId);
  Stream<TeamQueue> watchQueue(String queueId);
  
  // Matchmaking
  Future<TeamBattleMatch?> findMatch(TeamQueue queue);
  Future<TeamBattle> createTeamBattle(BattleTeam team1, BattleTeam team2, ...);
  
  // Queue Info
  Future<int> getQueueLength(int teamSize, String subject);
  Future<List<TeamQueue>> getActiveQueues();
}
```

#### TeamBattleService (extends EnhancedBattleService)
```dart
class TeamBattleService extends EnhancedBattleService {
  // Team Battle Management
  Future<TeamBattle> startTeamBattle(String battleId);
  Future<void> submitTeamAnswer(String battleId, String teamId, String userId, String answer);
  Future<void> endTeamBattle(String battleId);
  
  // Answer Processing
  TeamAnswer? selectBestTeamAnswer(List<TeamAnswer> answers);
  int calculateTeamScore(List<TeamAnswer> answers);
  
  // Statistics
  Future<TeamBattleStatistics> calculateTeamStatistics(TeamBattle battle);
  String? determineMVP(TeamBattle battle);
}
```

#### TeamChatService
```dart
class TeamChatService {
  // Chat Management
  Future<void> sendTeamMessage(String teamId, String userId, String message);
  Stream<List<TeamChatMessage>> watchTeamChat(String teamId);
  Future<void> sendQuickMessage(String teamId, String userId, QuickMessageType type);
  
  // Battle Chat
  Future<void> sendBattleTeamMessage(String battleId, String teamId, String userId, String message);
  Stream<List<TeamChatMessage>> watchBattleTeamChat(String battleId, String teamId);
}

class TeamChatMessage {
  final String messageId;
  final String userId;
  final String username;
  final String message;
  final DateTime timestamp;
  final TeamChatType type; // text, quickMessage, system
}

enum QuickMessageType {
  goodLuck,
  niceJob,
  hurryUp,
  iGotThis,
  needHelp,
  wellDone,
  thankYou,
}
```

### UI Screens

#### 1. Team Lobby Screen
- Team member list
- Ready check buttons
- Team chat
- Start battle button (captain only)
- Leave team button
- Invite friends button

#### 2. Team Formation Screen
- Create team form
- Team size selection (2v2, 3v3, 4v4)
- Team name input
- Invite system
- Quick match option (auto-fill with randoms)

#### 3. Team Queue Screen
- Waiting animation
- Estimated wait time
- Queue position
- Team chat while waiting
- Leave queue button
- Queue statistics

#### 4. Team Battle Screen (extends BattleScreen)
- Team scores display (both teams)
- Individual team member status
- Who answered what (team transparency)
- Team answer selection logic
- Team chat sidebar

#### 5. Team Results Screen
- Team victory/defeat
- Individual contributions
- MVP award
- Team statistics
- Play again option (with same team)

#### 6. Team Statistics Screen
- Team performance history
- Individual contribution graphs
- Team chemistry metrics
- MVP counts per player
- Best team compositions

## Implementation Phases

### Phase 1: Core Team System (40% - ~800 lines)
**Duration**: 3-4 hours

1. **Data Models**
   - BattleTeam model
   - TeamMember model
   - TeamQueue model
   - Enums (TeamRole, TeamStatus, TeamType)

2. **Team Service**
   - Create/disband team
   - Join/leave team
   - Team member management
   - Ready check system

3. **Firestore Structure**
   ```
   teams/
     {teamId}/
       teamName: string
       members: array
       captainId: string
       status: string
       createdAt: timestamp
   
   teamQueues/
     {queueId}/
       teamId: string
       subject: string
       difficulty: string
       teamSize: int
       queuedAt: timestamp
   ```

### Phase 2: Team Matchmaking (25% - ~600 lines)
**Duration**: 2-3 hours

1. **Matchmaking Service**
   - Queue management
   - Team matching algorithm
   - Wait time estimation
   - Match creation

2. **Queue Screen**
   - Waiting UI
   - Real-time queue updates
   - Leave queue functionality
   - Team chat integration

### Phase 3: Team Battle Gameplay (25% - ~600 lines)
**Duration**: 3-4 hours

1. **Team Battle Service**
   - Extended battle logic for teams
   - Team answer processing
   - Team score calculation
   - Statistics generation

2. **Team Battle Screen**
   - Extended battle UI for teams
   - Team member indicators
   - Team score displays
   - Answer submission coordination

3. **Answer Logic**
   - Fastest correct answer wins
   - Individual tracking
   - Contribution points

### Phase 4: Team UI & Polish (10% - ~400 lines)
**Duration**: 2-3 hours

1. **Team Formation Screen**
   - Create team UI
   - Invite system
   - Quick match option

2. **Team Lobby Screen**
   - Member list
   - Ready checks
   - Chat integration
   - Start battle

3. **Team Results Screen**
   - Victory/defeat display
   - Individual contributions
   - MVP announcement
   - Team statistics

4. **Team Statistics Screen**
   - Performance tracking
   - Chemistry metrics
   - Historical data

## User Flows

### Flow 1: Create Custom Team
```
User → Team Formation Screen
  ↓
Select team size (2v2/3v3/4v4)
  ↓
Enter team name
  ↓
Invite friends OR Quick Match (auto-fill)
  ↓
Team Lobby (wait for all members)
  ↓
Ready check (all members)
  ↓
Captain starts battle
  ↓
Queue for matchmaking
  ↓
Match found → Team Battle begins
```

### Flow 2: Quick Team Battle
```
User → Quick Match Button
  ↓
Select team size preference
  ↓
Auto-matched with random players
  ↓
Team Lobby (auto-filled team)
  ↓
Ready check
  ↓
Queue starts automatically
  ↓
Match found → Team Battle begins
```

### Flow 3: Team Battle Gameplay
```
Team Battle starts
  ↓
Question appears
  ↓
All team members can answer
  ↓
Fastest correct answer counts for team
  ↓
Individual contributions tracked
  ↓
Team scores update
  ↓
Next question
  ↓
(Repeat for all questions)
  ↓
Battle ends → Team Results
  ↓
MVP awarded
  ↓
Team statistics displayed
```

## Firestore Security Rules

```javascript
// Team access rules
match /teams/{teamId} {
  allow read: if request.auth != null && 
    request.auth.uid in resource.data.memberIds;
  allow create: if request.auth != null;
  allow update: if request.auth != null && 
    (request.auth.uid == resource.data.captainId ||
     request.auth.uid in resource.data.memberIds);
  allow delete: if request.auth != null && 
    request.auth.uid == resource.data.captainId;
}

// Team queue rules
match /teamQueues/{queueId} {
  allow read: if request.auth != null;
  allow create: if request.auth != null &&
    request.auth.uid == request.resource.data.captainId;
  allow delete: if request.auth != null &&
    request.auth.uid == resource.data.captainId;
}

// Team battles rules (extends existing battle rules)
match /teamBattles/{battleId} {
  allow read: if request.auth != null && 
    request.auth.uid in resource.data.participantIds;
  allow update: if request.auth != null && 
    request.auth.uid in resource.data.participantIds;
}
```

## Technical Considerations

### Synchronization
- Use Firestore real-time listeners for team updates
- Implement optimistic UI updates
- Handle network disconnections gracefully
- Queue persistence for rejoining

### Performance
- Efficient matchmaking algorithm (skill-based)
- Limit team chat message history (last 50 messages)
- Cache team data locally
- Batch Firestore writes where possible

### Edge Cases
- Player disconnection during battle
- Player leaving team mid-queue
- Captain leaving (auto-promote new captain)
- Team disbanding while in queue
- Answer submission conflicts
- Network latency differences

### Scalability
- Index team queries by status and size
- Limit active teams per user (max 3-5)
- Auto-disband inactive teams (7 days)
- Queue timeout (5 minutes, then retry)

## Testing Strategy

### Unit Tests
- Team service methods
- Matchmaking algorithm
- Answer selection logic
- Score calculation
- MVP determination

### Integration Tests
- Team creation flow
- Queue joining/leaving
- Match creation
- Battle completion
- Statistics generation

### Manual Testing Checklist
- [ ] Create team with 2/3/4 members
- [ ] Invite friends to team
- [ ] Quick match with random players
- [ ] Ready check system
- [ ] Queue joining
- [ ] Match found notification
- [ ] Team battle gameplay
- [ ] Answer submission
- [ ] Score updates
- [ ] Team chat
- [ ] MVP selection
- [ ] Team statistics
- [ ] Leave team
- [ ] Disband team
- [ ] Player disconnection handling

## Success Criteria

- ✅ Teams can be created with 2-4 members
- ✅ Matchmaking finds suitable opponents within 2 minutes
- ✅ Team battles run smoothly with real-time updates
- ✅ Individual contributions accurately tracked
- ✅ MVP correctly determined
- ✅ Team statistics properly recorded
- ✅ Zero compilation errors
- ✅ Smooth, intuitive user experience
- ✅ Handles edge cases gracefully

## Dependencies

### Existing Features
- EnhancedBattle system (Task 4)
- BattleStatistics (Task 5)
- Real-time synchronization
- User authentication
- Firestore database

### External Packages
- `cloud_firestore` - Team and queue storage
- `firebase_auth` - User identification
- `provider` - State management
- `flutter_chat_ui` (optional) - Team chat interface

## Estimated Timeline

| Phase | Duration | Lines |
|-------|----------|-------|
| Phase 1: Core Team System | 3-4 hours | ~800 |
| Phase 2: Matchmaking | 2-3 hours | ~600 |
| Phase 3: Battle Gameplay | 3-4 hours | ~600 |
| Phase 4: UI & Polish | 2-3 hours | ~400 |
| **Total** | **10-14 hours** | **~2,400** |

## Next Steps

1. Create data models (BattleTeam, TeamMember, TeamQueue)
2. Implement TeamService (create, join, leave, disband)
3. Set up Firestore collections and security rules
4. Build Team Formation Screen
5. Implement Team Lobby Screen
6. Create matchmaking service and queue system
7. Extend battle service for team battles
8. Build Team Battle Screen
9. Implement team statistics
10. Testing and polish

## Notes

- Team battles are more complex than 1v1 due to coordination
- Real-time sync is critical for good UX
- Consider starting with 2v2 only, then expand to 3v3 and 4v4
- Team chat is essential for coordination
- MVP system adds competitive element within teams
- Consider team achievements/badges in future

---

**Ready to begin Phase 1: Core Team System!** 🚀
