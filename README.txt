# NEXUS 2.0 setup

## Files
- `index.html`: complete frontend.
- `nexus-setup.sql`: database tables, row-level security and private storage bucket.

## Setup order
1. In Supabase, open SQL Editor and run all of `nexus-setup.sql`.
2. Open `index.html` and find `SUPABASE_URL` and `SUPABASE_KEY` near the bottom.
3. Paste your Supabase Project URL and your **publishable** key. Do not use a secret/service-role key.
4. Commit the updated `index.html` to your existing GitHub Pages repository.
5. Open the live website and sign in with your existing account.
6. Open Storage and upload a test file; then download and delete it to test the workflow.

## Included
- Existing authentication and public service list
- Overview and connection checks
- Private file upload, download and delete
- Application link launcher with add/edit/delete
- Existing service management
- Database connection check
- Private API endpoint directory
- Account/security information

## Important limitations
- GitHub Pages hosts static frontend files; it is not a VPS.
- Supabase provides managed database, authentication and storage.
- API Centre stores endpoint records only. It does not deploy API code. Use a serverless function platform to create real API endpoints.
- Usage is subject to the free-plan quotas and policies of the services.
- Disable public sign-ups in Supabase after creating your own account if this is a single-owner installation.
