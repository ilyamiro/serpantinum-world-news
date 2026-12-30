# World news

The news of the world as an open book on [Serpantinum](https://github.com/ilyamiro/serpantinum), from the publishers you choose.

- Turn the pages with the mouse wheel, the arrow keys or the tabs at the bottom, or drag a page by its outer edge
- The same story from several publishers is one entry, with a link to each of them
- A map that shows where the news happens: click a country or a region to read about it
- 257 sources in 35 languages, and any website or RSS feed you add
- Read articles without leaving the shell, save stories, search
- A widget in five looks: front page, cover, headlines, ticker and map

![World news](preview.png)

## Install

```sh
serpantinum plugin install serpantinum.world-news
```

It needs `python3`. The button that copies a link uses `wl-copy`.

Add **World news** to the bar and click it, or open it from the launcher. It starts with a few well-known sources in your language; choose others under **Sources**. The widget is in the widget list, and its look, topic and speed are in its settings.

## Commands

```sh
serpantinum plugin popup serpantinum.world-news news toggle
```

`Ctrl+F` searches, and `Esc` goes one step back.

## Privacy

There is no account, and no server in between. The plugin asks only the publishers you chose, for their feeds, their pictures and icons, and the articles you open. They see your address, as they do in a browser. If you type a website into **Sources**, that site is asked for its feeds.

Saved stories and what you have read are kept in `~/.local/share/serpantinum/plugin-data/serpantinum.world-news`, and the downloaded news in `~/.cache/serpantinum`.

It asks for the permission to run programs, for `python3`, and for internet access, for the publishers.

## Articles

Some publishers show their articles only to subscribers, or not to apps. Then you see the summary and a button that opens the site.

The news, names and logos belong to their publishers. This plugin is not made by any of them. The map is made from [Natural Earth](https://www.naturalearthdata.com), and the names of countries come from [Unicode CLDR](https://cldr.unicode.org).
