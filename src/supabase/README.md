# Supabase Integration

This folder contains configuration files for Supabase integration.

- `.env`: Environment variables containing API keys.
- `schema.sql`: Database schema used for user authentication and event data.

The frontend connects to Supabase using the anonymous key for public operations.
All private operations are secured through the service role key.
