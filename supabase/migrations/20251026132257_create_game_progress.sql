/*
  # Create Game Progress Tables

  1. New Tables
    - `game_progress`
      - `id` (uuid, primary key)
      - `user_id` (uuid) - References user_profiles
      - `game_theme` (text) - Type of game (waste_management, climate_change, sustainable_cities)
      - `current_level` (integer) - Current level reached
      - `highest_level` (integer) - Highest level completed
      - `total_score` (integer) - Total accumulated score
      - `created_at` (timestamptz)
      - `updated_at` (timestamptz)

    - `level_attempts`
      - `id` (uuid, primary key)
      - `user_id` (uuid) - References user_profiles
      - `game_theme` (text) - Type of game
      - `level_number` (integer) - Level attempted
      - `score` (integer) - Score achieved
      - `mistakes` (integer) - Number of mistakes made
      - `completed` (boolean) - Whether level was completed
      - `ai_feedback` (text) - AI-generated feedback for the attempt
      - `created_at` (timestamptz)

  2. Security
    - Enable RLS on both tables
    - Users can only access their own game progress
    - Users can only view and create their own level attempts
*/

CREATE TABLE IF NOT EXISTS game_progress (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  game_theme text NOT NULL,
  current_level integer DEFAULT 1,
  highest_level integer DEFAULT 0,
  total_score integer DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE(user_id, game_theme)
);

CREATE TABLE IF NOT EXISTS level_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  game_theme text NOT NULL,
  level_number integer NOT NULL,
  score integer DEFAULT 0,
  mistakes integer DEFAULT 0,
  completed boolean DEFAULT false,
  ai_feedback text,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE game_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE level_attempts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own game progress"
  ON game_progress FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own game progress"
  ON game_progress FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own game progress"
  ON game_progress FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can view own level attempts"
  ON level_attempts FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own level attempts"
  ON level_attempts FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_game_progress_user_theme
  ON game_progress(user_id, game_theme);

CREATE INDEX IF NOT EXISTS idx_level_attempts_user_theme
  ON level_attempts(user_id, game_theme, level_number);
