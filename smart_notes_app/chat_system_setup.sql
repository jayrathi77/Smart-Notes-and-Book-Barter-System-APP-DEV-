-- ============================================
-- Chat System Setup for Supabase
-- Run this in Supabase SQL Editor
-- ============================================

-- ============================================
-- 1. CREATE TABLES
-- ============================================

-- Transactions Table (for book requests)
CREATE TABLE IF NOT EXISTS transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  bookId UUID NOT NULL,
  buyerId UUID NOT NULL,
  sellerId UUID NOT NULL,
  status TEXT DEFAULT 'pending',
  paymentStatus TEXT DEFAULT 'pending',
  chatEnabled BOOLEAN DEFAULT false,
  timeline JSONB DEFAULT '[]',
  initialPaid BOOLEAN DEFAULT false,
  finalPaid BOOLEAN DEFAULT false,
  createdAt TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Chats Table
CREATE TABLE IF NOT EXISTS chats (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  bookId UUID NOT NULL,
  buyerId UUID NOT NULL,
  sellerId UUID NOT NULL,
  enabled BOOLEAN DEFAULT false,
  lastMessage TEXT,
  timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Messages Table
CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  chatId UUID NOT NULL,
  senderId UUID NOT NULL,
  text TEXT,
  fileUrl TEXT,
  fileType TEXT,
  timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- 2. CREATE INDEXES (for performance)
-- ============================================

CREATE INDEX IF NOT EXISTS idx_transactions_bookId ON transactions(bookId);
CREATE INDEX IF NOT EXISTS idx_transactions_buyerId ON transactions(buyerId);
CREATE INDEX IF NOT EXISTS idx_transactions_sellerId ON transactions(sellerId);
CREATE INDEX IF NOT EXISTS idx_transactions_status ON transactions(status);

CREATE INDEX IF NOT EXISTS idx_chats_bookId ON chats(bookId);
CREATE INDEX IF NOT EXISTS idx_chats_buyerId ON chats(buyerId);
CREATE INDEX IF NOT EXISTS idx_chats_sellerId ON chats(sellerId);

CREATE INDEX IF NOT EXISTS idx_messages_chatId ON messages(chatId);
CREATE INDEX IF NOT EXISTS idx_messages_senderId ON messages(senderId);

-- ============================================
-- 3. ENABLE ROW LEVEL SECURITY
-- ============================================

ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- ============================================
-- 4. RLS POLICIES
-- ============================================

-- Transactions: Users can see their own transactions
CREATE POLICY "Users can see own transactions" ON transactions
FOR SELECT
USING (buyerId = auth.uid() OR sellerId = auth.uid());

-- Transactions: Users can insert their own transactions
CREATE POLICY "Users can insert own transactions" ON transactions
FOR INSERT
WITH CHECK (buyerId = auth.uid());

-- Transactions: Users can update their own transactions
CREATE POLICY "Users can update own transactions" ON transactions
FOR UPDATE
USING (buyerId = auth.uid() OR sellerId = auth.uid())
WITH CHECK (buyerId = auth.uid() OR sellerId = auth.uid());

-- Chats: Users can see their own chats
CREATE POLICY "Users can see own chats" ON chats
FOR SELECT
USING (buyerId = auth.uid() OR sellerId = auth.uid());

-- Chats: Users can insert chats (system will handle this)
CREATE POLICY "Allow chat creation" ON chats
FOR INSERT
WITH CHECK (buyerId = auth.uid() OR sellerId = auth.uid());

-- Chats: Users can update their own chats
CREATE POLICY "Users can update own chats" ON chats
FOR UPDATE
USING (buyerId = auth.uid() OR sellerId = auth.uid())
WITH CHECK (buyerId = auth.uid() OR sellerId = auth.uid());

-- Messages: Users can see messages in their chats
CREATE POLICY "Users can see own messages" ON messages
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM chats 
    WHERE chats.id = messages.chatId 
    AND (chats.buyerId = auth.uid() OR chats.sellerId = auth.uid())
  )
);

-- Messages: Users can insert messages in their chats
CREATE POLICY "Users can insert own messages" ON messages
FOR INSERT
WITH CHECK (
  senderId = auth.uid()
  AND EXISTS (
    SELECT 1 FROM chats 
    WHERE chats.id = messages.chatId 
    AND (chats.buyerId = auth.uid() OR chats.sellerId = auth.uid())
  )
);

-- Messages: Users can update their own messages
CREATE POLICY "Users can update own messages" ON messages
FOR UPDATE
USING (senderId = auth.uid())
WITH CHECK (senderId = auth.uid());

-- ============================================
-- 5. DROP CONFLICTING POLICIES (if needed)
-- ============================================
-- Uncomment these if you get policy conflicts
-- DROP POLICY IF EXISTS "Users can see own transactions" ON transactions;
-- DROP POLICY IF EXISTS "Users can insert own transactions" ON transactions;
-- DROP POLICY IF EXISTS "Users can update own transactions" ON transactions;
-- DROP POLICY IF EXISTS "Users can see own chats" ON chats;
-- DROP POLICY IF EXISTS "Allow chat creation" ON chats;
-- DROP POLICY IF EXISTS "Users can update own chats" ON chats;
-- DROP POLICY IF EXISTS "Users can see own messages" ON messages;
-- DROP POLICY IF EXISTS "Users can insert own messages" ON messages;
-- DROP POLICY IF EXISTS "Users can update own messages" ON messages;

-- ============================================
-- 6. ENABLE REALTIME (for live updates)
-- ============================================

ALTER PUBLICATION supabase_realtime ADD TABLE transactions;
ALTER PUBLICATION supabase_realtime ADD TABLE chats;
ALTER PUBLICATION supabase_realtime ADD TABLE messages;
