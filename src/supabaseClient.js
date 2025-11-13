import { createClient } from '@supabase/supabase-js'

// replace these two values with your project credentials
const SUPABASE_URL = 'https://tivesfydawjqsytntipl.supabase.co'
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRpdmVzZnlkYXdqcXN5dG50aXBsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI4NDYwOTEsImV4cCI6MjA3ODQyMjA5MX0.RdWAoZ_4BbFE2Gi1n_9e5mr0sTBOaglbrrRv_Cy1-3M'

// create Supabase client
export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY)
