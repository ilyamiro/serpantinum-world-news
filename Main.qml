import QtQuick
import Quickshell
import Quickshell.Io
import qs.sdk

PluginMain {
    id: root

    readonly property var topics: ["world", "business", "technology", "science", "health", "sport", "culture"]
    readonly property var regions: ["europe", "middle_east", "africa", "asia", "north_america", "latin_america", "oceania"]
    readonly property var codes: ({ "ua": "uk", "zh_tw": "zh_TW" })
    readonly property string language: plugin ? (codes[plugin.shell.language] || plugin.shell.language) : "en"

    readonly property bool allowed: plugin !== null && plugin.permissions.has("exec") && plugin.permissions.has("network")
    readonly property bool alerts: plugin !== null && plugin.setting("alerts")
    readonly property bool watched: faces > 0 || popupShown || alerts
    readonly property double interval: (plugin ? plugin.setting("interval") : 30) * 60000
    readonly property double now: clock.date.getTime()

    readonly property var catalogue: parse(catalogueFile.text(), [])
    readonly property var own: plugin ? Array.from(plugin.setting("feeds") || []) : []
    readonly property var byId: {
        const result = {};
        for (const one of catalogue) result[one.id] = one;
        for (const one of own) result[one.id] = one;
        return result;
    }
    readonly property var chosen: {
        const kept = plugin ? plugin.setting("sources") : null;
        if (kept) return Array.from(kept).filter(id => byId[id]);
        const starters = catalogue.filter(one => one.start && one.lang === language);
        return (starters.length > 0 ? starters : catalogue.filter(one => one.start && one.lang === "en")).map(one => one.id);
    }
    readonly property var countries: parse(placesFile.text(), { "names": {} }).names
    readonly property string signature: JSON.stringify([chosen, own.map(one => one.url)])

    property var stories: []
    property var status: ({})
    property double updated: 0
    property double tried: 0
    property bool missing: false
    property bool broken: false
    property bool started: false
    property var job: null
    readonly property bool loading: job !== null
    property var jobs: []

    property var wants: ({})
    property var covered: []
    property string loadedFor: ""
    readonly property var sections: [].concat(...Object.values(wants)).filter((one, index, all) => (topics.includes(one) || regions.includes(one)) && one !== "world" && all.indexOf(one) === index).sort()

    property var saved: []
    property var read: ({})
    property var alerted: ({})
    property var logos: ({})
    property var logoTried: ({})

    property int faces: 0
    property bool popupShown: false
    property var opening: null
    property string place: ""

    readonly property bool unreachable: chosen.length > 0 && updated > 0 && chosen.every(id => status[id] && status[id].error !== "")
    readonly property string notice: {
        if (!plugin) return "";
        if (!allowed) return plugin.t("blocked", "Allow this plugin to run programs and use the internet in its settings");
        if (missing) return plugin.t("no_python", "Install Python 3 to load the news");
        if (chosen.length === 0) return plugin.t("no_sources", "Choose at least one source");
        if (stories.length > 0 || loading || !started) return "";
        if (broken || unreachable) return plugin.t("offline", "The news can't be reached");
        return "";
    }

    function parse(text, fallback) {
        try {
            return text.trim() === "" ? fallback : JSON.parse(text);
        } catch (error) {
            return fallback;
        }
    }

    function call(ask, options) {
        if (!allowed) return null;
        const started = plugin.run(["python3", "-I", plugin.path + "/news.py", plugin.cacheDir], {
            "input": JSON.stringify(ask),
            "timeout": 120000,
            "onLine": line => options.onReply(JSON.parse(line)),
            "onExit": (code, out, err) => {
                jobs = jobs.filter(one => one !== started);
                missing = code === -1;
                if (err.trim() !== "") plugin.log.warn(ask.do + ": " + err.trim().split("\n").pop());
                options.onEnd(code);
            }
        });
        if (started) jobs = jobs.concat([started]);
        return started;
    }

    function start() {
        stop();
        if (!allowed) return;
        load({ "offline": true });
    }

    function stop() {
        for (const one of jobs) one.stop();
        jobs = [];
        job = null;
    }

    function load(extra) {
        const mark = signature;
        const parts = sections;
        const offline = extra.offline === true;
        let replied = false;
        job = call(Object.assign({
            "do": "load",
            "sources": chosen.filter(id => !byId[id].url),
            "own": own.filter(one => chosen.includes(one.id)),
            "sections": parts
        }, extra), {
            "onReply": reply => {
                if (!reply.done && stories.length > 0) return;
                replied = true;
                if (offline && reply.stories.length === 0) return;
                stories = reply.stories;
                status = reply.sources;
                updated = Math.max(0, ...Object.values(reply.sources).map(one => one.time));
                if (reply.done && !offline) announce();
            },
            "onEnd": code => {
                job = null;
                broken = !replied;
                if (!offline) {
                    started = true;
                    loadedFor = mark;
                    covered = parts;
                    tried = Date.now();
                    fetchLogos();
                }
                ensure();
            }
        });
    }

    function ensure() {
        if (!allowed || !watched || job || catalogue.length === 0) return;
        if (missing && tried > 0 && Date.now() - tried < 60000) return;
        if (loadedFor !== signature || sections.some(one => !covered.includes(one))) load({ "age": 900 });
        else if (Date.now() - tried >= (unreachable || broken ? 120000 : interval)) load({ "age": interval / 1500 });
    }

    function refresh() {
        if (allowed && !job) load({ "age": 60 });
    }

    function want(key, parts) {
        if (JSON.stringify(wants[key] || []) === JSON.stringify(parts)) return;
        const next = Object.assign({}, wants);
        if (parts.length > 0) next[key] = parts;
        else delete next[key];
        wants = next;
    }

    function choose(ids) {
        plugin.setSetting("sources", ids);
    }

    function toggleSource(id) {
        choose(chosen.includes(id) ? chosen.filter(one => one !== id) : chosen.concat([id]));
    }

    function addFeed(feed) {
        const id = "own:" + feed.url;
        if (!byId[id]) plugin.setSetting("feeds", own.concat([{ "id": id, "name": feed.name, "lang": feed.lang, "url": feed.url }]));
        if (!chosen.includes(id)) choose(chosen.concat([id]));
    }

    function removeFeed(id) {
        choose(chosen.filter(one => one !== id));
        plugin.setSetting("feeds", own.filter(one => one.id !== id));
    }

    function find(text, done) {
        let reply = { "error": "offline" };
        return call({ "do": "find", "text": text }, { "onReply": said => reply = said, "onEnd": () => done(reply) });
    }

    function article(story, done) {
        let reply = { "error": "offline" };
        return call({ "do": "read", "url": story.link, "lang": story.lang }, { "onReply": said => reply = said, "onEnd": () => done(reply) });
    }

    function fetchLogos() {
        if (!watched || !allowed || unreachable) return;
        const sites = {};
        for (const story of stories) for (const one of [story].concat(story.others)) {
            if (!sites[one.source] && !logoTried[one.source]) sites[one.source] = one.link.split("/").slice(0, 3).join("/") + "/";
        }
        const list = Object.keys(sites).map(id => ({ "id": id, "site": sites[id] }));
        if (list.length === 0) return;
        logoTried = Object.assign({}, logoTried, sites);
        call({ "do": "logos", "sites": list }, {
            "onReply": reply => logos = Object.assign({}, logos, { [reply.id]: "file://" + reply.path }),
            "onEnd": () => {}
        });
    }

    function list(section) {
        if (section === "saved") return saved;
        if (section === "top") return stories.filter(story => story.sections.includes("top") || story.sections.includes("world"));
        if (section.startsWith("country:")) return stories.filter(story => story.places.includes(section.slice(8)));
        if (section.startsWith("source:")) return bySource(section.slice(7));
        if (regions.includes(section)) return stories.filter(story => story.regions.includes(section));
        return stories.filter(story => story.sections.includes(section));
    }

    function bySource(id) {
        const result = [];
        for (const story of stories) {
            const one = story.source === id ? story : story.others.find(other => other.source === id);
            if (one) result.push(Object.assign({}, story, one, { "others": [story].concat(story.others).filter(other => other.source !== id) }));
        }
        return result.sort((a, b) => b.time - a.time);
    }

    function search(text) {
        const words = text.toLowerCase().split(/\s+/).filter(word => word !== "");
        const seen = {};
        return stories.concat(saved).filter(story => {
            if (seen[story.id]) return false;
            seen[story.id] = true;
            const all = [story].concat(story.others).map(one => one.title + " " + one.text + " " + sourceName(one.source)).concat(story.places.map(countryName)).join(" ").toLowerCase();
            return words.every(word => all.includes(word));
        });
    }

    function counts() {
        const result = {};
        for (const story of stories) for (const code of story.places) result[code] = (result[code] || 0) + 1;
        return result;
    }

    function explain(code) {
        switch (code) {
        case "": return "";
        case "no_feed":
        case "empty": return plugin.t("no_feed", "No news feed found there");
        case "bad_address": return plugin.t("bad_address", "This is not a web address");
        case "refused": return plugin.t("refused", "The site does not let apps read it");
        case "gone": return plugin.t("gone", "This page no longer exists");
        case "unreadable": return plugin.t("unreadable", "This page can't be read");
        default: return plugin.t("no_answer", "The site does not answer");
        }
    }

    function sourceName(id) {
        return byId[id] ? byId[id].name : id.split("/")[2] || "";
    }

    function countryName(code) {
        return countries[code] || code;
    }

    function sectionName(section) {
        if (section.startsWith("country:")) return countryName(section.slice(8));
        if (section.startsWith("source:")) return sourceName(section.slice(7));
        return {
            "top": plugin.t("top", "Top stories"), "map": plugin.t("map", "News map"), "saved": plugin.t("saved", "Saved"), "sources": plugin.t("sources", "Sources"),
            "world": plugin.t("world", "World"), "business": plugin.t("business", "Business"), "technology": plugin.t("technology", "Technology"),
            "science": plugin.t("science", "Science"), "health": plugin.t("health", "Health"), "sport": plugin.t("sport", "Sport"), "culture": plugin.t("culture", "Culture"),
            "europe": plugin.t("europe", "Europe"), "middle_east": plugin.t("middle_east", "Middle East"), "africa": plugin.t("africa", "Africa"), "asia": plugin.t("asia", "Asia"),
            "north_america": plugin.t("north_america", "North America"), "latin_america": plugin.t("latin_america", "Latin America"), "oceania": plugin.t("oceania", "Oceania")
        }[section] || section;
    }

    function storyCount(count) {
        return plugin.t("story_count", "Stories: {n}").replace("{n}", count);
    }

    function age(time) {
        if (!time) return "";
        const minutes = Math.floor(Math.max(0, now - time) / 60000);
        if (minutes < 1) return plugin.t("just_now", "Just now");
        if (minutes < 60) return plugin.t("minutes_ago", "{n} min ago").replace("{n}", minutes);
        if (minutes < 1440) return plugin.t("hours_ago", "{n} h ago").replace("{n}", Math.floor(minutes / 60));
        return plugin.t("days_ago", "{n} d ago").replace("{n}", Math.floor(minutes / 1440));
    }

    function clockText(time) {
        if (now - time > 43200000) return age(time);
        return Qt.formatTime(new Date(time), plugin.shell.is12Hour ? "h:mm AP" : "HH:mm");
    }

    function byline(story) {
        return (plugin.shell.rtl ? "\u200f" : "\u200e") + ["\u2068" + sourceName(story.source) + "\u2069", age(story.time)].filter(part => part !== "").join("  ·  ");
    }

    function isRead(story) {
        return (story.ids || [story.id]).some(id => read[id]);
    }

    function markRead(story) {
        const next = Object.assign({}, read);
        for (const id of story.ids || [story.id]) next[id] = Date.now();
        read = next;
        keep();
    }

    function isSaved(story) {
        return story !== null && saved.some(one => one.link === story.link);
    }

    function toggleSaved(story) {
        saved = isSaved(story) ? saved.filter(one => one.link !== story.link) : [story].concat(saved);
        keep();
    }

    function recent(marks) {
        const limit = Date.now() - 30 * 86400000;
        const result = {};
        for (const id in marks) if (marks[id] > limit) result[id] = marks[id];
        return result;
    }

    function keep() {
        keptFile.setText(JSON.stringify({ "saved": saved, "read": recent(read), "alerted": recent(alerted) }));
    }

    function open(story) {
        opening = story;
        plugin.popups.open("news");
    }

    function announce() {
        const known = Object.keys(alerted).length > 0;
        const enough = Math.max(3, Math.ceil(chosen.length * 0.6));
        const news = stories.filter(story => story.count >= enough && !story.ids.some(id => alerted[id]));
        if (news.length === 0) return;
        const next = Object.assign({}, alerted);
        for (const story of news) for (const id of story.ids) next[id] = Date.now();
        alerted = next;
        keep();
        const story = news[0];
        if (!alerts || !known || Date.now() - story.newest > 3 * 3600000 || isRead(story)) return;
        plugin.notify(story.title, byline(story), {
            "icon": "",
            "buttons": [{ "text": plugin.t("read_story", "Read"), "onClicked": () => root.open(story) }]
        });
    }

    onAllowedChanged: {
        if (!allowed) loadedFor = "";
        start();
    }
    onNowChanged: ensure()
    onWatchedChanged: {
        ensure();
        fetchLogos();
    }
    onSignatureChanged: ensure()
    onSectionsChanged: ensure()
    onIntervalChanged: ensure()
    onPopupShownChanged: ensure()
    Component.onCompleted: {
        const kept = parse(keptFile.text(), {});
        saved = kept.saved || [];
        read = kept.read || {};
        alerted = kept.alerted || {};
        start();
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
        enabled: root.watched
    }

    FileView {
        id: catalogueFile

        path: root.plugin ? root.plugin.path + "/sources.json" : ""
        blockLoading: true
    }

    FileView {
        id: placesFile

        path: root.plugin ? root.plugin.path + "/places/" + root.language + ".json" : ""
        blockLoading: true
    }

    FileView {
        id: keptFile

        path: root.plugin ? root.plugin.dataDir + "/news.json" : ""
        blockLoading: true
        printErrors: false
    }
}
