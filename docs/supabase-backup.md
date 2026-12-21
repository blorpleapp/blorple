# Back up to your own Supabase project

Blorple can keep a copy of your data in a [Supabase](https://supabase.com) project that you own. Blorple has no server in between: the app talks to your project directly.

## Connect

1. Create a project in the [Supabase dashboard](https://supabase.com/dashboard/new). The free plan is enough to start.
2. In Blorple, open **Settings > Supabase backup** and tap **Yes, connect it**.
3. Pick one:
   - **Automatic.** Paste the project URL and an [access token](https://supabase.com/dashboard/account/tokens). The token needs database read and write, auth config read and write, and API key read. Blorple creates the tables, reads the publishable key and forgets the token.
   - **By hand.** Tap **Copy the SQL**, run it in the SQL editor of your project, then paste the project URL and the publishable key.
4. Sign up with an email and a password. This account exists only in your project.

Never paste a secret key or a `service_role` key. Blorple refuses them, because they give full access to your project.

## A new phone

On the welcome screen, tap **Log in**, connect the same project and log in with the same email and password. Your data comes back first, then new changes are backed up.

Signing out keeps your chats on the phone and remembers the project, so the next login only needs your password.

## What is stored

Every table starts with `blorple_`. Open the table editor in Supabase to read them.

| Table | Holds |
|---|---|
| `blorple_chats`, `blorple_messages` | Chats, messages, model, tokens per second |
| `blorple_code_sessions`, `blorple_code_messages` | Code mode sessions |
| `blorple_documents`, `blorple_document_chunks` | Knowledge base text |
| `blorple_files` | Index of pictures and recordings. The files are in the private `blorple` storage bucket |
| `blorple_profile`, `blorple_settings`, `blorple_personas`, `blorple_prompts`, `blorple_skills`, `blorple_projects`, `blorple_automations`, `blorple_memories`, `blorple_notes`, `blorple_models` | Profile, settings, what you created, and the list of your models |
| `blorple_secrets`, `blorple_vault` | API keys and connection tokens, encrypted |
| `blorple_runs` | Every reply attempt: model, settings, timing, retry number and the reason it failed |
| `blorple_errors`, `blorple_activity`, `blorple_jobs`, `blorple_devices` | Error log, activity log, backup runs and your phones |

Model files are not uploaded. The list of installed models is.

## Security

- Each row belongs to one account. Row level security stops other accounts in the same project from reading it.
- API keys and connection tokens are encrypted on the phone before they are uploaded. The key is locked with your account password. That password also goes to your Supabase project when you log in, so this protects against someone who reads the database, not against someone who controls the project.
- Chats are stored as normal text, so that you can read and search them. Anyone with access to your Supabase dashboard can read them too.
- ChatGPT sign-in and connector sign-ins stay on the phone.

## Good to know

- If the same chat changed on two phones, both versions are kept.
- If many items disappear from the phone at once, Blorple asks before deleting them from the backup.
- Supabase pauses free projects after about a week without use. Open the dashboard to start it again.
- The free plan has 500 MB of database space and 1 GB of files, with 50 MB per file.
- To delete the backup, delete the tables and the `blorple` bucket, or the whole project, in Supabase.
