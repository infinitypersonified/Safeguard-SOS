-- Safeguard Emergency Response System - Supabase Database Schema
-- Run this SQL in your Supabase SQL Editor

-- =====================================================
-- FIRST: COMPLETE CLEANUP (Run these first to remove old objects)
-- =====================================================

-- Drop triggers and functions first
DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS update_updated_at_column();
DROP FUNCTION IF EXISTS public.handle_new_user();
DROP FUNCTION IF EXISTS is_admin();

-- Drop tables (CASCADE will handle dependent objects)
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS sos_alerts CASCADE;
DROP TABLE IF EXISTS location_history CASCADE;
DROP TABLE IF EXISTS profiles CASCADE;

-- Drop existing policies (ignore errors if they don't exist)
DO $$ 
BEGIN
    DROP POLICY IF EXISTS "Users can view their own profile" ON profiles;
    DROP POLICY IF EXISTS "Users can update their own profile" ON profiles;
    DROP POLICY IF EXISTS "Admins can view all profiles" ON profiles;
    DROP POLICY IF EXISTS "Anyone can view all sos_alerts" ON sos_alerts;
    DROP POLICY IF EXISTS "Authenticated users can create sos_alerts" ON sos_alerts;
    DROP POLICY IF EXISTS "Admins can update sos_alerts" ON sos_alerts;
    DROP POLICY IF EXISTS "Users can view their own location history" ON location_history;
    DROP POLICY IF EXISTS "Users can insert their own location" ON location_history;
    DROP POLICY IF EXISTS "Admins can view all location history" ON location_history;
    DROP POLICY IF EXISTS "Users can view their own notifications" ON notifications;
    DROP POLICY IF EXISTS "Authenticated users can create notifications" ON notifications;
    DROP POLICY IF EXISTS "Users can update their own notifications" ON notifications;
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Some policies may not exist: %', SQLERRM;
END $$;

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- PROFILES TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS profiles (
    id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
    email TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('student', 'admin')) DEFAULT 'student',
    full_name TEXT,
    matric_number TEXT,
    phone_number TEXT,
    emergency_contact TEXT,
    department TEXT,
    -- New fields for student profile
    address TEXT,
    ongoing_sickness TEXT,
    blood_type TEXT,
    allergies TEXT,
    genotype TEXT,
    profile_image TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Policies for profiles
CREATE POLICY "Users can view their own profile"
    ON profiles FOR SELECT
    USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
    ON profiles FOR UPDATE
    USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile"
    ON profiles FOR INSERT
    WITH CHECK (auth.uid() = id);

-- Allow authenticated users to view profiles (needed for sign-in and admin checks)
-- Using auth.role() to avoid recursion
CREATE POLICY "Authenticated users can view all profiles"
    ON profiles FOR SELECT
    USING (auth.role() = 'authenticated');
    
-- Allow service role to do anything (bypasses RLS for admin functions)
-- This is handled via anon key in the app which has service_role permissions

-- =====================================================
-- SOS ALERTS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS sos_alerts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES auth.users ON DELETE SET NULL,
    user_name TEXT,
    user_email TEXT,
    matric_number TEXT,
    phone_number TEXT,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    address TEXT,
    status TEXT NOT NULL CHECK (status IN ('pending', 'acknowledged', 'resolved')) DEFAULT 'pending',
    resolved_by TEXT,
    resolved_at TIMESTAMP WITH TIME ZONE,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE sos_alerts ENABLE ROW LEVEL SECURITY;

-- Policies for sos_alerts
CREATE POLICY "Anyone can view all sos_alerts"
    ON sos_alerts FOR SELECT
    USING (true);

CREATE POLICY "Authenticated users can create sos_alerts"
    ON sos_alerts FOR INSERT
    WITH CHECK (auth.role() = 'authenticated');

-- Allow admins to update alerts - check role from JWT claims
CREATE POLICY "Admins can update sos_alerts"
    ON sos_alerts FOR UPDATE
    USING ((auth.jwt() ->> 'role') = 'admin');

-- =====================================================
-- LOCATION HISTORY TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS location_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES auth.users ON DELETE CASCADE,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    accuracy DOUBLE PRECISION,
    altitude DOUBLE PRECISION,
    speed DOUBLE PRECISION,
    heading DOUBLE PRECISION,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE location_history ENABLE ROW LEVEL SECURITY;

-- Policies for location_history
CREATE POLICY "Users can view their own location history"
    ON location_history FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own location"
    ON location_history FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Allow admins to view all location - use JWT claims instead of profiles table
CREATE POLICY "Admins can view all location history"
    ON location_history FOR SELECT
    USING ((auth.jwt() ->> 'role') = 'admin');

-- =====================================================
-- NOTIFICATIONS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES auth.users ON DELETE CASCADE,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('sos_alert', 'system', 'reminder')) DEFAULT 'system',
    data JSONB,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Policies for notifications
CREATE POLICY "Users can view their own notifications"
    ON notifications FOR SELECT
    USING (auth.uid() = user_id OR user_id IS NULL);

CREATE POLICY "Authenticated users can create notifications"
    ON notifications FOR INSERT
    WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can update their own notifications"
    ON notifications FOR UPDATE
    USING (auth.uid() = user_id);

-- =====================================================
-- INDEXES FOR PERFORMANCE
-- =====================================================
CREATE INDEX IF NOT EXISTS idx_sos_alerts_status ON sos_alerts(status);
CREATE INDEX IF NOT EXISTS idx_sos_alerts_created_at ON sos_alerts(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sos_alerts_user_id ON sos_alerts(user_id);
CREATE INDEX IF NOT EXISTS idx_location_history_user_id ON location_history(user_id);
CREATE INDEX IF NOT EXISTS idx_location_history_timestamp ON location_history(timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON notifications(is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON notifications(created_at DESC);

-- =====================================================
-- FUNCTIONS
-- =====================================================

-- Function to auto-create profile on user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, role)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'role', 'student')
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-create profile
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for profiles updated_at
DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
CREATE TRIGGER update_profiles_updated_at
    BEFORE UPDATE ON profiles
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- REALTIME SUBSCRIPTIONS
-- =====================================================
-- Enable realtime for sos_alerts
ALTER PUBLICATION supabase_realtime ADD TABLE sos_alerts;

-- Enable realtime for notifications
ALTER PUBLICATION supabase_realtime ADD TABLE notifications;

-- =====================================================
-- ROW LEVEL SECURITY POLICIES (Additional)
-- =====================================================

-- Function to check if user is admin using JWT claims instead of profiles table
-- This avoids infinite recursion
CREATE OR REPLACE FUNCTION is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN (auth.jwt() ->> 'role') = 'admin';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- SAMPLE DATA (Optional - for testing)
-- =====================================================

-- Uncomment to insert sample admin user
-- INSERT INTO auth.users (id, email, raw_user_meta_data)
-- VALUES (
--     uuid_generate_v4(),
--     'admin@example.com',
--     '{"role": "admin"}'::jsonb
-- );

-- =====================================================
-- COMPLETE!
-- =====================================================
