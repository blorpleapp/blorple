# Connectors

Connectors let a model use your other apps and files while it answers. Open them with **+ > Connectors** in a chat, or under **Settings > Connectors**. Tools must be on for the chat.

## Services

| Service | How you connect |
|---|---|
| Notion, Linear, Jira and Confluence, Todoist, Sentry, Airtable, Supabase, Hugging Face | Sign in with your browser |
| GitHub | Paste a personal access token |
| Context7 | No account needed |
| Any other MCP server | Paste its address, and a token if it needs one |
| An MCP server that runs as a program | Paste its command, and approve it. It runs on a device connected in Code. See [MCP programs](MCP_PROGRAMS.md) |

Blorple has no server in between. The app talks to the service directly, using the service's own MCP server. What the model reads from a service becomes part of the chat, so it is sent to the model you are using. A model on your phone keeps it on your phone.

Your sign-in is stored in the phone's secure storage. It is not part of any backup, so sign in again on a new phone. To end it, open the connector in Settings and tap **Sign out**.

## Folders

Tap **Obsidian** or **Phone folder** and pick the vault or folder in Android's own picker. Blorple can only reach the folders you pick, and needs no storage permission.

- The model can search the folder and read text files such as Markdown, CSV and code, up to 1 MB each.
- Saving a file always shows you the path and the text first.
- Files and folders whose name starts with a dot, such as `.obsidian`, are never read or changed.
- Remove a folder under **Settings > Connectors**. The files stay where they are.

Folders also work in Strict Offline. Services do not, because they need the internet.

## What needs your approval

Every service action asks first, and so does saving to a folder. Reading a folder you picked does not. To let a service look things up freely, open it in Settings and turn on **Read without asking**. Only tools the service marks as read-only are covered, so creating, changing and deleting still ask.

Each connector has a switch in the chat's **Connectors** sheet that turns it off for that chat only.
