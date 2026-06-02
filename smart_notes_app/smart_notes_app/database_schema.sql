-- ============================================
-- Smart Notes and Book Barter System
-- Complete Database Schema
-- ============================================

-- Drop existing tables if they exist
DROP TABLE IF EXISTS messages CASCADE;
DROP TABLE IF EXISTS chats CASCADE;
DROP TABLE IF EXISTS transactions CASCADE;
DROP TABLE IF EXISTS requests CASCADE;
DROP TABLE IF EXISTS books CASCADE;
DROP TABLE IF EXISTS notes CASCADE;
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE books (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  author TEXT NOT NULL,
  subject TEXT,
  description TEXT,
  actualPrice DOUBLE PRECISION,
  sellingPrice DOUBLE PRECISION,
  mode TEXT,
  condition TEXT,
  imageUrls TEXT[],
  "ownerId" UUID NOT NULL,
  "ownerName" TEXT,
  status TEXT DEFAULT 'available',
  available BOOLEAN DEFAULT true,
  "createdAt" TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);


CREATE TABLE transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "bookId" UUID NOT NULL,
  "buyerId" UUID NOT NULL,
  "sellerId" UUID NOT NULL,
  status TEXT DEFAULT 'pending',
  "paymentStatus" TEXT DEFAULT 'pending',
  "chatEnabled" BOOLEAN DEFAULT false,
  timeline JSONB DEFAULT '[]',
  "initialPaid" BOOLEAN DEFAULT false,
  "finalPaid" BOOLEAN DEFAULT false,
  "estimatedDelivery" TIMESTAMP WITH TIME ZONE,
  participants TEXT[],
  "chatId" UUID,
  "bookTitle" TEXT,
  "sellerName" TEXT,
  "buyerName" TEXT,
  "ownerId" UUID,
  "borrowerId" UUID,
  "bookMode" TEXT,
  "createdAt" TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE chats (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "bookId" UUID NOT NULL,
  "bookTitle" TEXT,
  "buyerId" UUID NOT NULL,
  "sellerId" UUID,
  "ownerId" UUID NOT NULL,
  participants TEXT[],
  enabled BOOLEAN DEFAULT false,
  "lastMessage" TEXT,
  timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "chatId" UUID NOT NULL,
  "senderId" UUID NOT NULL,
  text TEXT,
  "fileUrl" TEXT,
  "fileType" TEXT,
  timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "userId" UUID NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  type TEXT NOT NULL,
  "isRead" BOOLEAN DEFAULT false,
  "createdAt" TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE notes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  subject TEXT,
  description TEXT,
  fileUrl TEXT,
  priceLabel TEXT,
  "ownerId" UUID NOT NULL,
  "ownerName" TEXT,
  type TEXT,
  "createdAt" TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
-- ============================================
-- 7. USERS TABLE
-- ============================================
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  avatarUrl TEXT
);

-- ============================================
-- 8. REQUESTS TABLE
-- ============================================
CREATE TABLE requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  "bookId" UUID NOT NULL,
  "requesterId" UUID NOT NULL,
  "ownerId" UUID NOT NULL,
  status TEXT DEFAULT 'pending',
  "createdAt" TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================

-- INDEXES FOR PERFORMANCE
CREATE INDEX idx_books_ownerId ON books("ownerId");
CREATE INDEX idx_books_available ON books(available);
CREATE INDEX idx_books_status ON books(status);
CREATE INDEX idx_books_mode ON books(mode);

CREATE INDEX idx_transactions_bookId ON transactions("bookId");
CREATE INDEX idx_transactions_buyerId ON transactions("buyerId");
CREATE INDEX idx_transactions_sellerId ON transactions("sellerId");
CREATE INDEX idx_transactions_status ON transactions(status);

CREATE INDEX idx_chats_bookId ON chats("bookId");
CREATE INDEX idx_chats_buyerId ON chats("buyerId");
CREATE INDEX idx_chats_ownerId ON chats("ownerId");

CREATE INDEX idx_messages_chatId ON messages("chatId");
CREATE INDEX idx_messages_senderId ON messages("senderId");

CREATE INDEX idx_notifications_userId ON notifications("userId");
CREATE INDEX idx_notifications_createdAt ON notifications("createdAt");

CREATE INDEX idx_notes_ownerId ON notes("ownerId");
CREATE INDEX idx_notes_createdAt ON notes("createdAt");

CREATE INDEX idx_requests_bookId ON requests("bookId");
CREATE INDEX idx_requests_requesterId ON requests("requesterId");
CREATE INDEX idx_requests_ownerId ON requests("ownerId");
CREATE INDEX idx_requests_status ON requests(status);

CREATE INDEX idx_users_email ON users(email);

-- ============================================

-- 9. ENABLE REALTIME (for live updates)
ALTER PUBLICATION supabase_realtime ADD TABLE transactions;
ALTER PUBLICATION supabase_realtime ADD TABLE chats;
ALTER PUBLICATION supabase_realtime ADD TABLE messages;
ALTER PUBLICATION supabase_realtime ADD TABLE notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE notes;
ALTER PUBLICATION supabase_realtime ADD TABLE books;
ALTER PUBLICATION supabase_realtime ADD TABLE requests;
ALTER PUBLICATION supabase_realtime ADD TABLE users;
