-- ============================================================================
-- NUTRILENS DATABASE SCHEMA (PostgreSQL Compatible)
-- Renders DDL for User Profiles and Food Log entries.
-- ============================================================================

-- Enable UUID extension if required for primary keys
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ----------------------------------------------------------------------------
-- TABLE: user_profiles
-- Stores user health statistics and API credentials.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS user_profiles (
    user_id VARCHAR(255) PRIMARY KEY DEFAULT uuid_generate_v4(),
    height DECIMAL(5, 2) NOT NULL CHECK (height > 0), -- in cm
    weight DECIMAL(5, 2) NOT NULL CHECK (weight > 0), -- in kg
    target_bmi DECIMAL(4, 2) NOT NULL CHECK (target_bmi > 0),
    gender VARCHAR(50) NOT NULL DEFAULT 'General',
    age INTEGER NOT NULL CHECK (age > 0 AND age < 125),
    
    -- Connection Configuration settings
    backend_url VARCHAR(255) DEFAULT '',
    internal_secret VARCHAR(255) DEFAULT '',
    gemini_api_key VARCHAR(255) DEFAULT '',
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Trigger to automatically update updated_at timestamp on profile change
CREATE OR REPLACE FUNCTION update_user_profiles_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_user_profiles_timestamp
BEFORE UPDATE ON user_profiles
FOR EACH ROW
EXECUTE FUNCTION update_user_profiles_timestamp();


-- ----------------------------------------------------------------------------
-- TABLE: food_entries
-- Stores estimated nutritional results from scans (excludes raw descriptions).
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS food_entries (
    id VARCHAR(255) PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id VARCHAR(255) NOT NULL REFERENCES user_profiles(user_id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    
    -- Macronutrients in grams
    protein DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (protein >= 0),
    fat DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (fat >= 0),
    carbs DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (carbs >= 0),
    
    -- Micronutrients
    fiber DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (fiber >= 0), -- in grams
    iron DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (iron >= 0), -- in milligrams
    sodium DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (sodium >= 0), -- in milligrams
    calcium DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (calcium >= 0), -- in milligrams
    potassium DECIMAL(6, 2) NOT NULL DEFAULT 0.00 CHECK (potassium >= 0), -- in milligrams
    
    -- Automatically calculated derived calories (4 kcal/g protein/carbs, 9 kcal/g fat)
    calories DECIMAL(8, 2) GENERATED ALWAYS AS (
        (protein * 4.0) + (fat * 9.0) + (carbs * 4.0)
    ) STORED,
    
    logged_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- ----------------------------------------------------------------------------
-- INDEXES & PERFORMANCE OPTIMIZATIONS
-- ----------------------------------------------------------------------------

-- Indexes for rapid daily log lookups by user and date ranges
CREATE INDEX IF NOT EXISTS idx_food_entries_user_date 
ON food_entries(user_id, logged_at DESC);

-- Index for weekly and monthly aggregation queries
CREATE INDEX IF NOT EXISTS idx_food_entries_logged_at 
ON food_entries(logged_at);


-- ----------------------------------------------------------------------------
-- TABLE: leased_tokens (Optional / Auditing)
-- Used if you want to track, audit, or manually revoke tokens in a database.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS leased_tokens (
    id SERIAL PRIMARY KEY,
    user_id VARCHAR(255) NOT NULL REFERENCES user_profiles(user_id) ON DELETE CASCADE,
    token_hash VARCHAR(64) NOT NULL UNIQUE, -- SHA-256 hash of token to prevent theft via db leak
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    is_revoked BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Index for rapid cleanup of expired leased tokens
CREATE INDEX IF NOT EXISTS idx_leased_tokens_expires_at ON leased_tokens(expires_at);
