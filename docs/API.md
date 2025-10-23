# Flaire API Documentation

## Overview

The Flaire API provides a comprehensive set of endpoints for managing study sessions, flashcards, battles, groups, and user data. All API endpoints are RESTful and return JSON responses.

## Base URL

```
https://api.flaire.com/v1
```

## Authentication

All API requests require authentication using a Bearer token in the Authorization header:

```
Authorization: Bearer <your-token>
```

## Rate Limiting

- **Free Tier**: 100 requests per hour
- **Premium Tier**: 1000 requests per hour
- **Enterprise Tier**: 10000 requests per hour

Rate limit headers are included in all responses:
- `X-RateLimit-Limit`: Maximum requests per hour
- `X-RateLimit-Remaining`: Remaining requests in current window
- `X-RateLimit-Reset`: Time when the rate limit resets

## Error Handling

All errors follow a consistent format:

```json
{
  "error": {
    "code": "ERROR_CODE",
    "message": "Human readable error message",
    "details": {}
  }
}
```

### Common Error Codes

| Code | HTTP Status | Description |
|------|-------------|-------------|
| `UNAUTHORIZED` | 401 | Invalid or missing authentication |
| `FORBIDDEN` | 403 | Insufficient permissions |
| `NOT_FOUND` | 404 | Resource not found |
| `VALIDATION_ERROR` | 422 | Request validation failed |
| `RATE_LIMITED` | 429 | Rate limit exceeded |
| `INTERNAL_ERROR` | 500 | Internal server error |

## Endpoints

### Authentication

#### POST /auth/login
Authenticate user with email and password.

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "user": {
      "id": "user123",
      "email": "user@example.com",
      "displayName": "John Doe",
      "isEmailVerified": true
    },
    "tokens": {
      "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "expiresIn": 3600
    }
  }
}
```

#### POST /auth/register
Register a new user account.

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "password123",
  "displayName": "John Doe",
  "phoneNumber": "+1234567890"
}
```

#### POST /auth/refresh
Refresh access token using refresh token.

**Request Body:**
```json
{
  "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

#### POST /auth/logout
Logout user and invalidate tokens.

### User Management

#### GET /user/profile
Get current user profile.

**Response:**
```json
{
  "success": true,
  "data": {
    "id": "user123",
    "email": "user@example.com",
    "displayName": "John Doe",
    "profilePhoto": "https://example.com/photo.jpg",
    "phoneNumber": "+1234567890",
    "isEmailVerified": true,
    "preferences": {
      "language": "en",
      "notifications": true,
      "darkMode": false
    },
    "statistics": {
      "totalXP": 1500,
      "currentLevel": 5,
      "dailyStreak": 7,
      "totalStudyTime": 120
    }
  }
}
```

#### PUT /user/profile
Update user profile.

**Request Body:**
```json
{
  "displayName": "John Smith",
  "phoneNumber": "+1234567890",
  "preferences": {
    "language": "en",
    "notifications": true,
    "darkMode": true
  }
}
```

### Study Sessions

#### GET /study/sessions
Get user's study sessions.

**Query Parameters:**
- `page` (optional): Page number (default: 1)
- `limit` (optional): Items per page (default: 20)
- `subject` (optional): Filter by subject
- `startDate` (optional): Filter by start date (ISO 8601)
- `endDate` (optional): Filter by end date (ISO 8601)

**Response:**
```json
{
  "success": true,
  "data": {
    "sessions": [
      {
        "id": "session123",
        "subject": "Mathematics",
        "duration": 30,
        "cardsReviewed": 25,
        "accuracy": 0.85,
        "startTime": "2024-01-01T10:00:00Z",
        "endTime": "2024-01-01T10:30:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 100,
      "pages": 5
    }
  }
}
```

#### POST /study/sessions
Create a new study session.

**Request Body:**
```json
{
  "subject": "Mathematics",
  "duration": 30,
  "cardsReviewed": 25,
  "accuracy": 0.85,
  "startTime": "2024-01-01T10:00:00Z",
  "endTime": "2024-01-01T10:30:00Z"
}
```

### Flashcards

#### GET /flashcards/decks
Get flashcard decks.

**Query Parameters:**
- `page` (optional): Page number (default: 1)
- `limit` (optional): Items per page (default: 20)
- `subject` (optional): Filter by subject
- `isPublic` (optional): Filter by public/private

**Response:**
```json
{
  "success": true,
  "data": {
    "decks": [
      {
        "id": "deck123",
        "name": "Basic Math",
        "subject": "Mathematics",
        "cardCount": 50,
        "isPublic": true,
        "createdAt": "2024-01-01T10:00:00Z",
        "createdBy": "user123"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 50,
      "pages": 3
    }
  }
}
```

#### POST /flashcards/decks
Create a new flashcard deck.

**Request Body:**
```json
{
  "name": "Advanced Calculus",
  "subject": "Mathematics",
  "description": "Advanced calculus concepts",
  "isPublic": false,
  "cards": [
    {
      "front": "What is the derivative of x²?",
      "back": "2x"
    }
  ]
}
```

### Battles

#### GET /battles
Get available battles.

**Query Parameters:**
- `page` (optional): Page number (default: 1)
- `limit` (optional): Items per page (default: 20)
- `status` (optional): Filter by status (waiting, in_progress, completed)
- `subject` (optional): Filter by subject

**Response:**
```json
{
  "success": true,
  "data": {
    "battles": [
      {
        "id": "battle123",
        "hostId": "user123",
        "hostName": "John Doe",
        "subject": "Mathematics",
        "difficulty": "medium",
        "numQuestions": 10,
        "status": "waiting",
        "participants": 1,
        "maxParticipants": 2,
        "createdAt": "2024-01-01T10:00:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 25,
      "pages": 2
    }
  }
}
```

#### POST /battles
Create a new battle.

**Request Body:**
```json
{
  "subject": "Mathematics",
  "difficulty": "medium",
  "numQuestions": 10,
  "maxParticipants": 2,
  "documentId": "doc123"
}
```

#### POST /battles/{battleId}/join
Join an existing battle.

#### POST /battles/{battleId}/start
Start a battle (host only).

#### POST /battles/{battleId}/submit
Submit answer to battle question.

**Request Body:**
```json
{
  "questionIndex": 0,
  "answer": "A"
}
```

### Groups

#### GET /groups
Get study groups.

**Query Parameters:**
- `page` (optional): Page number (default: 1)
- `limit` (optional): Items per page (default: 20)
- `subject` (optional): Filter by subject
- `type` (optional): Filter by type (public, private)

**Response:**
```json
{
  "success": true,
  "data": {
    "groups": [
      {
        "id": "group123",
        "name": "Math Study Group",
        "description": "Advanced mathematics study group",
        "subject": "Mathematics",
        "memberCount": 15,
        "maxMembers": 50,
        "type": "public",
        "createdAt": "2024-01-01T10:00:00Z",
        "createdBy": "user123"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 30,
      "pages": 2
    }
  }
}
```

#### POST /groups
Create a new study group.

**Request Body:**
```json
{
  "name": "Physics Study Group",
  "description": "Study group for physics concepts",
  "subject": "Physics",
  "type": "public",
  "maxMembers": 30
}
```

#### POST /groups/{groupId}/join
Join a study group.

#### POST /groups/{groupId}/leave
Leave a study group.

### File Management

#### POST /files/upload
Upload a file.

**Request Body:** Multipart form data
- `file`: File to upload
- `folder` (optional): Folder to upload to
- `metadata` (optional): Additional metadata

**Response:**
```json
{
  "success": true,
  "data": {
    "id": "file123",
    "fileName": "document.pdf",
    "fileSize": 1024000,
    "fileType": "documents",
    "downloadUrl": "https://storage.googleapis.com/...",
    "thumbnailUrl": "https://storage.googleapis.com/...",
    "uploadDate": "2024-01-01T10:00:00Z"
  }
}
```

#### GET /files
Get user's files.

**Query Parameters:**
- `page` (optional): Page number (default: 1)
- `limit` (optional): Items per page (default: 20)
- `folder` (optional): Filter by folder
- `fileType` (optional): Filter by file type

#### DELETE /files/{fileId}
Delete a file.

### Analytics

#### GET /analytics/user
Get user analytics.

**Query Parameters:**
- `startDate` (optional): Start date (ISO 8601)
- `endDate` (optional): End date (ISO 8601)

**Response:**
```json
{
  "success": true,
  "data": {
    "totalStudyTime": 120,
    "totalCardsReviewed": 500,
    "averageAccuracy": 0.85,
    "battleParticipations": 10,
    "fileUploads": 5,
    "groupActivities": 15,
    "aiTutorInteractions": 25,
    "studySessions": 30
  }
}
```

#### GET /analytics/performance
Get app performance metrics.

**Query Parameters:**
- `startDate` (optional): Start date (ISO 8601)
- `endDate` (optional): End date (ISO 8601)

## WebSocket Events

The API also supports WebSocket connections for real-time updates:

### Connection
```
wss://api.flaire.com/v1/ws?token=<your-token>
```

### Events

#### Battle Updates
```json
{
  "type": "battle_update",
  "data": {
    "battleId": "battle123",
    "event": "question_started",
    "questionIndex": 0,
    "timeRemaining": 30
  }
}
```

#### Group Messages
```json
{
  "type": "group_message",
  "data": {
    "groupId": "group123",
    "messageId": "msg123",
    "senderId": "user123",
    "senderName": "John Doe",
    "content": "Hello everyone!",
    "timestamp": "2024-01-01T10:00:00Z"
  }
}
```

#### Notifications
```json
{
  "type": "notification",
  "data": {
    "id": "notif123",
    "type": "study_reminder",
    "title": "Study Time!",
    "body": "Time for your daily study session",
    "data": {
      "subject": "Mathematics",
      "sessionId": "session123"
    }
  }
}
```

## SDKs

Official SDKs are available for:
- [Flutter/Dart](https://pub.dev/packages/flaire_sdk)
- [JavaScript/TypeScript](https://www.npmjs.com/package/flaire-sdk)
- [Python](https://pypi.org/project/flaire-sdk/)
- [Java](https://mvnrepository.com/artifact/com.flaire/sdk)

## Support

For API support, please contact:
- Email: api-support@flaire.com
- Documentation: https://docs.flaire.com
- Status Page: https://status.flaire.com

