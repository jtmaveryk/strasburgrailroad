// Offline interaction smoke test for our own generated dashboard. No browser or remote fetch.
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const assert = require("node:assert/strict");
const page = fs.readFileSync(path.join(__dirname, "../../performance/mesh/index.html"), "utf8");
const script = page.match(/<script>\s*([\s\S]+?)<\/script>/)[1];
const payload = page.match(/<script id="source" type="application\/json">([\s\S]+?)<\/script>/)[1];
const data = JSON.parse(payload);
const nodes = new Map();
function node(id) {
    return { id, querySelectorAll() { return []; }, querySelector() { return null; } };
}
for (const tag of page.split("<script")[0].matchAll(/\bid="([^"]+)"/g)) {
    assert(!nodes.has(tag[1]), "Duplicate id " + tag[1]);
    nodes.set(tag[1], node(tag[1]));
}
nodes.set("source", {textContent:payload});
const legend = node("legend");
let click;
const document = {
    getElementById(id) {
        assert(nodes.has(id), "Missing element " + id);
        return nodes.get(id);
    },
    querySelector(name) {
        assert.equal(name, ".legend");
        return legend;
    },
    addEventListener(name, callback) {
        assert.equal(name, "click");
        click = callback;
    },
};
vm.runInNewContext(script,{document,URL:{}},{timeout:5000});
nodes.get("cabJump").onclick();
assert.equal(nodes.get("cabkeys").open, true);
let tests = 0;
function verify(group, row, metric) {
    const get = (id) => nodes.get(id);
    const name = group.rows[row][0];
    assert.equal(get("row").value, row);
    assert.equal(get("metric").value, metric);
    assert(get("measure").textContent.startsWith(group.metrics[metric][1]));
    assert(get("summary").textContent.startsWith(name));
    assert.equal((get("compare").innerHTML.match(/data-row=/g)||[]).length, group.rows.length);
    assert.equal((get("full").innerHTML.match(/data-metric=/g)||[]).length, group.metrics.length);
    assert(!/\b(NaN|undefined|Infinity)\b/.test(get("compare").innerHTML + get("full").innerHTML));
    tests++;
}
const press = (id, dataset) => {
    const target = {dataset, closest(q) { return q === "button" ? target : nodes.get(id); }};
    click({target});
};
const choose = (id, value) => nodes.get(id).onchange({target:{value:String(value)}});
for (const [t, tab] of data.tabs.entries()) {
    press("nav",{tab:t});
    assert.equal(nodes.get("title").textContent, tab.title);
    for (const [i, group] of tab.groups.entries()) {
        choose("group", i);
        const last = group.rows.length-1;
        for (const [m] of group.metrics.entries()) {
            choose("metric", m);
            verify(group, Number(nodes.get("row").value), m);
        }
        choose("row",last);
        press("full",{metric:0});
        verify(group,last,0);
        press("compare",{row:0});
        verify(group,0,0);
        if (t === 0) {
            press("cards",{metric:1});
            verify(group,group.focus,1);
        }
    }
}
console.log("Verified", tests, "dashboard states across", data.tabs.length, "tabs with a simulated DOM.");
