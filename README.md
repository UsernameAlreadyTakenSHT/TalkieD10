# TalkieD10

A friendlier configuration editor for the Midland D10 (PMR446 / DMR446) handheld radio.

![The editor with the default configuration loaded](docs/screenshot.png)

It edits the `.rdt` files of the official programming software (D10 1.04). The official software is still needed to send a file to the radio.

## Use

Open `editeur/index.html` in a browser. Click **New** to start from the built-in default file, or open an existing `.rdt` file. Nothing is installed and nothing leaves the computer.

## Contents

- `editeur/index.html`: the editor, a single self-contained page.
- `tools/`: scripts used to decode the file format by driving the official software (`d10auto.ps1`, `mapform.ps1`), field maps (`maps/`, `optmap.txt`) and the byte-for-byte test page generator (`mktest.py`). The test files it compares against are saved by the official software and are not included.
- `sheet-example.pdf`: example of the printable sheet.

## Status

Every page the official software shows is covered. Files changed by the editor, then reopened and saved again by the official software, come out byte-for-byte identical. Direct USB programming is not done.

Not affiliated with Midland.
