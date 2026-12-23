# Character cards

Blorple imports SillyTavern character cards, version 1 and 2, as a PNG picture
or a JSON file: `+` in a chat > **Persona** > **Manage** > the import button.

| Card field | In Blorple |
| --- | --- |
| `name` | Persona name, up to 60 characters |
| `system_prompt` | Start of the instructions. Without it: "You are *name*." |
| `description`, `personality`, `scenario` | Added to the instructions, 16,000 characters in all |
| `first_mes` | Greeting. It opens every new chat with this persona, up to 4,000 characters |
| `character_book` | A lorebook linked to the persona |
| `creator`, `tags` | Shown in the import preview only |
| `{{char}}`, `{{user}}` | Filled in when the card is imported |
| `mes_example`, `alternate_greetings`, `post_history_instructions`, the picture itself | Not used |

The persona gets a new pixel avatar. You can edit its name, instructions and
greeting afterwards.

A file is turned down when it is larger than 8 MB, when the PNG has no
character data (screenshots and compressed copies lose it), when it is not a
card at all, or when the card has no name. Blorple tells you which one it was.
