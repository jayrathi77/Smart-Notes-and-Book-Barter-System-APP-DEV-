-- ============================================
-- Smart Notes and Book Barter System
-- Row Level Security (RLS) Policies - SIMPLE VERSION
-- ============================================


-- Drop all existing policies for all tables
DROP POLICY IF EXISTS "Allow read books" ON books;
DROP POLICY IF EXISTS "Allow insert books" ON books;
DROP POLICY IF EXISTS "Allow update books" ON books;
DROP POLICY IF EXISTS "Allow delete books" ON books;

DROP POLICY IF EXISTS "Users can see own transactions" ON transactions;
DROP POLICY IF EXISTS "Users can insert own transactions" ON transactions;
DROP POLICY IF EXISTS "Users can update own transactions" ON transactions;

DROP POLICY IF EXISTS "Users can see own chats" ON chats;
DROP POLICY IF EXISTS "Allow chat lookup" ON chats;
DROP POLICY IF EXISTS "Allow chat creation" ON chats;
DROP POLICY IF EXISTS "Users can update own chats" ON chats;

DROP POLICY IF EXISTS "Users can see own messages" ON messages;
DROP POLICY IF EXISTS "Users can insert own messages" ON messages;
DROP POLICY IF EXISTS "Users can update own messages" ON messages;

DROP POLICY IF EXISTS "Users can see own notifications" ON notifications;
DROP POLICY IF EXISTS "System can insert notifications" ON notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON notifications;
DROP POLICY IF EXISTS "Users can delete own notifications" ON notifications;

DROP POLICY IF EXISTS "Users can see own notes" ON notes;
DROP POLICY IF EXISTS "Users can insert own notes" ON notes;
DROP POLICY IF EXISTS "Users can update own notes" ON notes;
DROP POLICY IF EXISTS "Users can delete own notes" ON notes;

DROP POLICY IF EXISTS "Users can see own requests" ON requests;
DROP POLICY IF EXISTS "Users can insert own requests" ON requests;
DROP POLICY IF EXISTS "Users can update own requests" ON requests;
DROP POLICY IF EXISTS "Users can delete own requests" ON requests;

DROP POLICY IF EXISTS "Users can see own user row" ON users;
DROP POLICY IF EXISTS "Users can update own user row" ON users;
-- ============================================
-- USERS TABLE POLICIES
-- ============================================

-- Users can read their own user row
CREATE POLICY "Users can see own user row" ON users
FOR SELECT
USING (id::text = auth.uid()::text);

-- Users can update their own user row
CREATE POLICY "Users can update own user row" ON users
FOR UPDATE
USING (id::text = auth.uid()::text)
WITH CHECK (id::text = auth.uid()::text);
-- ============================================
-- REQUESTS TABLE POLICIES
-- ============================================

-- Users can see requests where they are requester or owner
CREATE POLICY "Users can see own requests" ON requests
FOR SELECT
USING ("requesterId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text);

-- Users can insert requests as requester
CREATE POLICY "Users can insert own requests" ON requests
FOR INSERT
WITH CHECK ("requesterId"::text = auth.uid()::text);

-- Users can update their own requests
CREATE POLICY "Users can update own requests" ON requests
FOR UPDATE
USING ("requesterId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text)
WITH CHECK ("requesterId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text);

-- Users can delete their own requests
CREATE POLICY "Users can delete own requests" ON requests
FOR DELETE
USING ("requesterId"::text = auth.uid()::text);

-- ============================================
-- BOOKS TABLE POLICIES
-- ============================================

-- Allow anyone to read books
CREATE POLICY "Allow read books" ON books
FOR SELECT USING (true);

-- Allow users to insert their own books
CREATE POLICY "Allow insert books" ON books
FOR INSERT WITH CHECK ("ownerId"::text = auth.uid()::text);

-- Allow book owners to update their books
CREATE POLICY "Allow update books" ON books
FOR UPDATE USING ("ownerId"::text = auth.uid()::text);

-- Allow book owners to delete their books
CREATE POLICY "Allow delete books" ON books
FOR DELETE USING ("ownerId"::text = auth.uid()::text);

-- ============================================
-- TRANSACTIONS TABLE POLICIES
-- ============================================

-- Users can see their own transactions
CREATE POLICY "Users can see own transactions" ON transactions
FOR SELECT
USING ("buyerId"::text = auth.uid()::text OR "sellerId"::text = auth.uid()::text);

-- Users can insert their own transactions
CREATE POLICY "Users can insert own transactions" ON transactions
FOR INSERT
WITH CHECK ("buyerId"::text = auth.uid()::text);

-- Users can update their own transactions
CREATE POLICY "Users can update own transactions" ON transactions
FOR UPDATE
USING ("buyerId"::text = auth.uid()::text OR "sellerId"::text = auth.uid()::text)
WITH CHECK ("buyerId"::text = auth.uid()::text OR "sellerId"::text = auth.uid()::text);

-- ============================================
-- CHATS TABLE POLICIES
-- ============================================

-- Users can see their own chats
CREATE POLICY "Users can see own chats" ON chats
FOR SELECT
USING ("buyerId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text);

-- Allow users to check if chat exists (for createOrGetChat function)
CREATE POLICY "Allow chat lookup" ON chats
FOR SELECT
USING ("buyerId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text OR enabled = false);

-- Users can insert chats (system will handle this)
CREATE POLICY "Allow chat creation" ON chats
FOR INSERT
WITH CHECK ("buyerId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text);

-- Users can update their own chats
CREATE POLICY "Users can update own chats" ON chats
FOR UPDATE
USING ("buyerId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text)
WITH CHECK ("buyerId"::text = auth.uid()::text OR "ownerId"::text = auth.uid()::text);

-- ============================================
-- MESSAGES TABLE POLICIES
-- ============================================

-- Users can see messages in their chats
CREATE POLICY "Users can see own messages" ON messages
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM chats
    WHERE chats.id = messages."chatId"
    AND (chats."buyerId"::text = auth.uid()::text OR chats."ownerId"::text = auth.uid()::text)
  )
);

-- Users can insert messages in their chats
CREATE POLICY "Users can insert own messages" ON messages
FOR INSERT
WITH CHECK (
  "senderId"::text = auth.uid()::text
  AND EXISTS (
    SELECT 1 FROM chats
    WHERE chats.id = messages."chatId"
    AND (chats."buyerId"::text = auth.uid()::text OR chats."ownerId"::text = auth.uid()::text)
  )
);

-- Users can update their own messages
CREATE POLICY "Users can update own messages" ON messages
FOR UPDATE
USING ("senderId"::text = auth.uid()::text)
WITH CHECK ("senderId"::text = auth.uid()::text);

-- ============================================
-- NOTIFICATIONS TABLE POLICIES
-- ============================================

-- Users can see their own notifications
CREATE POLICY "Users can see own notifications" ON notifications
FOR SELECT
USING ("userId"::text = auth.uid()::text);

-- System can insert notifications
CREATE POLICY "System can insert notifications" ON notifications
FOR INSERT
WITH CHECK (true);

-- Users can update their own notifications
CREATE POLICY "Users can update own notifications" ON notifications
FOR UPDATE
USING ("userId"::text = auth.uid()::text)
WITH CHECK ("userId"::text = auth.uid()::text);

-- Users can delete their own notifications
CREATE POLICY "Users can delete own notifications" ON notifications
FOR DELETE
USING ("userId"::text = auth.uid()::text);

-- ============================================

-- NOTES TABLE POLICIES
-- ============================================

-- Users can see their own notes
CREATE POLICY "Users can see own notes" ON notes
FOR SELECT
USING ("ownerId"::text = auth.uid()::text);

-- Users can insert their own notes
CREATE POLICY "Users can insert own notes" ON notes
FOR INSERT
WITH CHECK ("ownerId"::text = auth.uid()::text);

-- Users can update their own notes
CREATE POLICY "Users can update own notes" ON notes
FOR UPDATE
USING ("ownerId"::text = auth.uid()::text)
WITH CHECK ("ownerId"::text = auth.uid()::text);

-- Users can delete their own notes
CREATE POLICY "Users can delete own notes" ON notes
FOR DELETE
USING ("ownerId"::text = auth.uid()::text);
