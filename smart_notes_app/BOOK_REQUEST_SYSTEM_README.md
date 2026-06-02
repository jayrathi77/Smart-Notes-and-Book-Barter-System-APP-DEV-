# Smart Notes and Book Barter System
## Complete Book Request and Chat Implementation

### 📋 Overview
This is a production-ready implementation of a book request and chat system using Supabase and Flutter. The system allows users to request books, accept/reject requests, and chat in real-time with a WhatsApp-like interface.

---

## 🗄️ Database Schema

### Tables Created:
1. **books** - Book listings
2. **requests** - Book requests with status tracking
3. **chats** - Chat rooms for accepted requests
4. **messages** - Real-time messages within chats

### Key Features:
- UUID primary keys for security
- Foreign key relationships with CASCADE delete
- Unique constraint to prevent duplicate requests
- Status check constraints (pending, accepted, rejected)
- Timestamps for all records
- Performance indexes on all foreign keys

---

## 🔒 Security (RLS Policies)

### Books Table:
- **SELECT**: Anyone can read books
- **INSERT**: Only book owners can create books
- **UPDATE/DELETE**: Only book owners can modify/delete

### Requests Table:
- **SELECT**: Requester or owner can view requests
- **INSERT**: Only requesters can create requests
- **UPDATE**: Only owners can update request status

### Chats Table:
- **SELECT**: Only chat participants can view chats
- **INSERT**: Only if request status is 'accepted'

### Messages Table:
- **SELECT**: Only chat participants can view messages
- **INSERT**: Only chat participants can send messages

### Automated Security:
- **Trigger**: Automatically rejects other requests when one is accepted
- **Trigger**: Updates book availability when request status changes
- **Database Constraint**: Prevents duplicate requests per user per book

---

## 📱 Flutter Implementation

### Models Created:
1. **Book** (`lib/models/book_new.dart`)
   - id, title, author, userId, available, createdAt

2. **BookRequest** (`lib/models/book_request.dart`)
   - id, bookId, requesterId, ownerId, status, createdAt
   - Helpers: isPending, isAccepted, isRejected

3. **BookChat** (`lib/models/book_chat.dart`)
   - id, bookId, requestId, user1Id, user2Id, createdAt
   - Helper: isParticipant(userId)

4. **BookMessage** (`lib/models/book_message.dart`)
   - id, chatId, senderId, message, createdAt

### Service Layer:
**BookRequestService** (`lib/services/book_request_service.dart`)

#### Methods:
- `requestBook(bookId, ownerId)` - Create a new request
- `fetchIncomingRequests(userId)` - Stream of incoming requests
- `fetchMyRequests(userId)` - Stream of user's requests
- `acceptRequest(requestId, bookId)` - Accept and create chat
- `rejectRequest(requestId)` - Reject a request
- `getChatForRequest(requestId)` - Get chat for accepted request
- `getUserChats(userId)` - Stream of user's chats
- `sendMessage(chatId, message)` - Send a message
- `getMessages(chatId)` - Real-time message stream
- `getUserRequestForBook(bookId)` - Check if user already requested

### UI Screens:

#### 1. Owner Dashboard (`lib/screens/owner_dashboard_screen.dart`)
- Shows all incoming requests
- Accept/Reject buttons for pending requests
- Status indicators (pending/accepted/rejected)
- Color-coded status badges
- Real-time updates via streams

#### 2. Chat Detail (`lib/screens/book_chat_detail_screen.dart`)
- WhatsApp-like green theme (#075E54)
- Chat bubbles (left for received, right for sent)
- Real-time message streaming
- Timestamp display
- Emoji and attachment buttons
- Auto-scroll to latest message
- Empty state with helpful message

---

## 🚀 Setup Instructions

### Step 1: Execute SQL Schema
Run `database_schema.sql` in Supabase SQL Editor to create tables and indexes.

### Step 2: Apply RLS Policies
Run `rls_policies.sql` in Supabase SQL Editor to enable security.

### Step 3: Add Models to Project
Copy the model files to `lib/models/`:
- book_new.dart
- book_request.dart
- book_chat.dart
- book_message.dart

### Step 4: Add Service
Copy `book_request_service.dart` to `lib/services/`

### Step 5: Add Screens
Copy the screen files to `lib/screens/`:
- owner_dashboard_screen.dart
- book_chat_detail_screen.dart

### Step 6: Add Provider
Add BookRequestService to your provider setup in main.dart:
```dart
MultiProvider(
  providers: [
    // ... existing providers
    ChangeNotifierProvider(create: (_) => BookRequestService()),
  ],
  child: MyApp(),
)
```

---

## 💡 Usage Examples

### Request a Book:
```dart
try {
  await BookRequestService().requestBook(
    bookId: book.id,
    ownerId: book.userId,
  );
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Request sent!')),
  );
} catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e')),
  );
}
```

### Accept Request:
```dart
await BookRequestService().acceptRequest(
  requestId,
  bookId,
);
// Chat is automatically created
```

### Send Message:
```dart
await BookRequestService().sendMessage(
  chatId: chat.id,
  message: "Hello, when can we meet?",
);
```

### Navigate to Chat:
```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => BookChatDetailScreen(
      chatId: chat.id,
      bookTitle: book.title,
    ),
  ),
);
```

---

## 🔧 Core Logic Flow

### Request Flow:
1. User clicks "Request Book"
2. `requestBook()` inserts into requests table
3. Status = 'pending'
4. Duplicate request prevented by UNIQUE constraint

### Accept Flow:
1. Owner clicks "Accept"
2. `acceptRequest()` updates status to 'accepted'
3. Trigger rejects all other pending requests for this book
4. Trigger sets book.available = false
5. Chat row is created with user1_id and user2_id
6. Chat is now enabled for both users

### Reject Flow:
1. Owner clicks "Reject"
2. `rejectRequest()` updates status to 'rejected'
3. Book remains available for other requests

### Chat Flow:
1. Chat only accessible if request.status = 'accepted'
2. Only participants (user1_id, user2_id) can access
3. Real-time streaming via Supabase .stream()
4. Messages stored with timestamps
5. RLS ensures security at database level

---

## 🎨 UI Features

### WhatsApp-like Chat:
- Green header (#075E54)
- Light gray background (#ECE5DD)
- Green bubbles for sent messages (#DCF8C6)
- White bubbles for received messages
- Timestamps on each message
- Avatar placeholders
- Emoji and attachment buttons
- Auto-scroll to latest message
- Empty state with helpful message

### Request Cards:
- Status color coding (orange/green/red)
- Status icons (hourglass/check/cancel)
- Request ID display
- Book ID display
- Requester ID display
- Timestamp
- Accept/Reject buttons (pending only)

---

## 🛡️ Security Features

1. **RLS Policies**: Database-level security
2. **Unique Constraint**: Prevents duplicate requests
3. **Triggers**: Automated status management
4. **Foreign Keys**: Data integrity
5. **CASCADE Delete**: Clean data removal
6. **Authentication**: All operations require auth.uid()
7. **Participant Check**: Chat access limited to participants

---

## 📊 Real-time Features

All data streams use Supabase `.stream()` for real-time updates:
- Incoming requests stream
- My requests stream
- User chats stream
- Messages stream

UI updates automatically when data changes in database.

---

## 🧪 Testing Checklist

- [ ] User can request a book
- [ ] Duplicate requests are prevented
- [ ] Owner sees incoming requests
- [ ] Owner can accept request
- [ ] Chat is created on acceptance
- [ ] Other requests are auto-rejected
- [ ] Book availability updates
- [ ] Owner can reject request
- [ ] Chat is accessible only by participants
- [ ] Messages send in real-time
- [ ] Messages stream in real-time
- [ ] UI updates automatically

---

## 📝 Notes

- The system uses UUIDs for all IDs
- All timestamps are in UTC
- Status values: 'pending', 'accepted', 'rejected'
- Chat is only created when request is accepted
- Book availability is managed by database triggers
- All security is enforced at database level via RLS

---

## 🎯 Production Ready

This implementation is production-ready with:
- ✅ Complete database schema
- ✅ Comprehensive RLS policies
- ✅ Automated security triggers
- ✅ Real-time data streaming
- ✅ WhatsApp-like UI
- ✅ Error handling
- ✅ Duplicate prevention
- ✅ Data integrity constraints
- ✅ Clean code structure
- ✅ Type-safe models
