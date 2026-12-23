# Transcripts

Blorple turns a recording or an audio file into text on the phone. The sound is
never uploaded. Each phrase gets the time it was said, so you can tap a line and
hear it.

## Make one

1. Open Settings › Audio & Speech.
2. Choose the spoken language. If you leave it on automatic, the model decides.
3. Record, or choose an audio file.
4. The first time, Blorple offers to download a speech model.

The text appears line by line. You can leave the page and use the rest of the
app. If you stop it, or the phone closes the app, **Continue** goes on from the
last finished phrase.

## Speech models

| Model | Download | Languages | Runs on |
|---|---|---|---|
| Whisper Tiny (English) | 42 MB | English | LiteRT-LM |
| Qwen3-ASR 0.6B | 972 MB | English and many others | llama.cpp |

Both come from Hugging Face at a fixed revision, and Blorple checks the SHA-256
of every file before it uses it. An older Whisper Tiny bundle you installed
before keeps working.

An English model is never used for another language. If no installed model
understands the language you chose, Blorple says so and names one that does.

## Where the times come from

Speech models of this size are poor at saying *when* something was said, and
some of them make times up. Blorple does not ask the model. It listens for
pauses first and cuts the recording there, into pieces of at most 15 seconds.
The model reads one piece at a time, and the time you see is where that piece
starts in the sound.

This means:

- A time marks the start of a phrase, not of each word.
- Silence is skipped, so the model cannot invent text for it.
- With loud background noise or music, pauses are harder to find and the pieces
  get longer.
- A piece the model could not read is shown as "Not understood". You can tap it
  to hear it, and type the text yourself.

## Speaker changes

**Guess speaker changes** marks the places where the voice sounds different from
the one before. It compares the pitch and tone of the pieces. It does not know
how many people there are or who is speaking, and it is wrong more often with
similar voices, short answers or people talking over each other. It is off until
you turn it on, and it never changes the text.

## Notes

**Create notes** lets a chat model write a summary and action items. A long
transcript is read in parts, then joined. Times in the notes are checked against
the transcript, and a time that is not in it is removed. Read the notes before
you rely on them, because a small model can miss things or get them wrong.

If the chat model does not run on the phone, Blorple asks before it sends the
text.

## Search and sources

Add a transcript to Knowledge Base and chats can use it. A source from it has a
button that opens the recording at that place.

## Save and share

Text, Markdown, or subtitles (SRT). Transcripts are part of your backups. The
recordings themselves are not in the `.pllm` file, so on a new phone you get the
text without the sound.

## Limits

- Recordings can be up to 4 hours long.
- The phone's own decoder reads the file, so a rare format may not open.
- The chat model is unloaded while a recording is transcribed if there is not
  enough memory for both. A reply that is being written is never interrupted.
- Dictation and voice mode use the phone's speech service, not these models.
