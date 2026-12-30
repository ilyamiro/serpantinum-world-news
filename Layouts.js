.pragma library

var pages = [
    [[0, 0, 12, 8, "lead"], [0, 8, 6, 4, "brief"], [6, 8, 6, 4, "brief"]],
    [[0, 0, 7, 6.6, "photo"], [7, 0, 5, 3.3, "brief"], [7, 3.3, 5, 3.3, "brief"], [0, 6.6, 12, 2.7, "strip"], [0, 9.3, 12, 2.7, "strip"]],
    [[0, 0, 12, 3, "strip"], [0, 3, 6, 5.6, "photo"], [6, 3, 6, 5.6, "photo"], [0, 8.6, 6, 3.4, "brief"], [6, 8.6, 6, 3.4, "brief"]],
    [[0, 0, 5, 4.2, "brief"], [0, 4.2, 5, 4.2, "brief"], [5, 0, 7, 8.4, "photo"], [0, 8.4, 6, 3.6, "brief"], [6, 8.4, 6, 3.6, "brief"]],
    [[0, 0, 6, 5.4, "photo"], [6, 0, 6, 5.4, "photo"], [0, 5.4, 12, 3.3, "strip"], [0, 8.7, 6, 3.3, "brief"], [6, 8.7, 6, 3.3, "brief"]]
];
var words = [[0, 0, 12, 3.4, "banner"], [0, 3.4, 6, 4.3, "brief"], [6, 3.4, 6, 4.3, "brief"], [0, 7.7, 6, 4.3, "brief"], [6, 7.7, 6, 4.3, "brief"]];
var few = [
    [],
    [[0, 0, 12, 9, "lead"]],
    [[0, 0, 12, 8, "lead"], [0, 8, 12, 4, "strip"]],
    pages[0]
];
var order = [[0, 1], [2, 3], [4, 1], [3, 2], [1, 4]];

function isPlain(cell) {
    return cell[4] === "brief" || cell[4] === "banner";
}

function weight(cell) {
    return cell[2] * cell[3];
}

function take(rest, cells) {
    const result = [];
    const byWeight = cells.map((cell, index) => index).sort((a, b) => weight(cells[b]) - weight(cells[a]) || a - b);
    for (const index of byWeight) {
        const near = rest.slice(0, isPlain(cells[index]) ? 4 : 14);
        const fitting = near.findIndex(story => (story.picture === "") === isPlain(cells[index]));
        const story = rest.splice(Math.max(0, fitting), 1)[0];
        result.push({ "id": story.id, "story": story, "cell": cells[index] });
    }
    return result;
}

function compose(stories, most) {
    const spreads = [];
    const rest = stories.slice();
    while (rest.length > 0 && spreads.length < most) {
        const spread = [];
        for (const index of order[spreads.length % order.length]) {
            const pictured = rest.slice(0, 14).filter(story => story.picture !== "").length;
            const plain = pictured === 0 || pictured === 1 && rest.length > 4;
            const wanted = plain ? words : pages[index];
            spread.push(take(rest, rest.length >= wanted.length ? wanted : (plain ? words.slice(0, rest.length) : few[Math.min(3, rest.length)])));
        }
        spreads.push(spread);
    }
    return spreads.length > 0 ? spreads : [[[], []]];
}
