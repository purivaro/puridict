// คำนวณผลของฟังก์ชันจริงจาก dict-app.js (หน้าเว็บ /dict/) กับทุกรายการใน combined.sqlite
// เพื่อยืนยันว่า lib/utils/entry_view.dart ตัด/เลือกข้อความเหมือนเว็บทุกตัวอักษร
//
//   git -C <pali-thunder> show origin/master:pali/page/dict/js/dict-app.js > /tmp/dict-app.js
//   sqlite3 assets/data/combined.sqlite "select data_json from entries order by rowid" > /tmp/entries.jsonl
//   node tool/web_parity/web-expected.js /tmp/dict-app.js /tmp/entries.jsonl > /tmp/expected.jsonl
//   PARITY_FILE=/tmp/expected.jsonl flutter test test/entry_view_test.dart
//
// เว็บแก้ตรรกะเมื่อไร → แก้ entry_view.dart ตาม แล้วรันใหม่ทั้งพจนานุกรม (ตัวอย่างใน test/fixtures คัดจากผลนี้)
const fs = require("fs");
const vm = require("vm");
const [, , appPath, entriesPath] = process.argv;
const src = fs.readFileSync(appPath, "utf8");
// ตัดเฉพาะส่วนฟังก์ชันล้วน (ตั้งแต่ const TH ถึงก่อน glossesSimilar) — ไม่เขียนใหม่
const start = src.indexOf("\tconst TH =");
const end = src.indexOf("\t// รวมแถวที่เป็นคำเดียวกันความหมายเดียวกันข้ามภาค");
if (start < 0 || end < 0) throw new Error("หาส่วนฟังก์ชันใน dict-app.js ไม่เจอ");
const ctx = {};
vm.createContext(ctx);
vm.runInContext(src.slice(start, end) + "\n;this.api = { fw, cleanNote, formSteps, noteIsNew, vigrahaIsNew, usage, thai };", ctx);
const { fw, cleanNote, formSteps, noteIsNew, vigrahaIsNew, usage } = ctx.api;

// ยกจาก computed parts() และ x() ของ dict-app.js (ตรรกะเดียวกันทุกบรรทัด เปลี่ยนแค่ this.selected → e)
function parts(e) {
	const c = e.etymology && e.etymology.components;
	if (!Array.isArray(c)) return [];
	const tone = (r) => /ธาตุ/.test(r) ? "root" : /ปัจจัย/.test(r) ? "suf" : /บทหน้า|อุปสัค/.test(r) ? "pre" : "other";
	const fs = formSteps(e.meanings_original) || {};
	const out = c.filter((x) => x && x.part).map((x) => ({ part: x.part, role: x.role || "", meaning: x.meaning || "", note: x.note || "", tone: tone(x.role || "") }));
	const root = out.find((p) => p.tone === "root");
	if (root && fs.upasagga && !root.note.includes(fs.upasagga)) root.note = "ด้วยอำนาจอุปสัค แปลว่า " + fs.upasagga;
	if (fs.vib && !out.some((p) => /วิภัตติ/.test(p.role))) out.push({ part: fs.vib.part, role: fs.vib.name, meaning: "", note: "", tone: "vib" });
	return out;
}
function x(e) {
	const g = e.grammar || {};
	const chain = Array.isArray(g.compound_chain) ? g.compound_chain : [];
	let ctype = g.compound_type || "";
	if (chain.length > 1) {
		const outer = chain.find((st) => !st.internal) || chain[chain.length - 1];
		const inners = chain.filter((st) => st !== outer && st.internal !== false).map((st) => st.type).filter(Boolean);
		if (outer && outer.type) ctype = inners.length ? outer.type + " มี " + (inners.length > 1 ? inners.slice(0, -1).join(" ") + " และ " + inners[inners.length - 1] : inners[0]) + " เป็นภายใน" : outer.type;
	}
	const raw = e.meanings_original && e.meanings_original !== e.meaning ? e.meanings_original : "";
	const fsx = formSteps(fw(raw)) || { ops: [], result: "", ref: "" };
	const note = cleanNote(e.note);
	const ctxPali = (usage(e) || {}).pali || "";
	const ps = parts(e);
	const vibPart = ((e.etymology && Array.isArray(e.etymology.components) ? e.etymology.components : []).find((c) => c && /วิภัตติ/.test(c.role || "")) || {}).part || (fsx.vib && fsx.vib.part);
	return {
		ctype, ops: fsx.ops || [], opsResult: fsx.result || "", ref: fsx.ref || "",
		note, showNote: noteIsNew(note, fsx),
		examples: (e.examples || []).filter((ex) => !(ctxPali && ex && (ex === ctxPali || ex.form === ctxPali))).length,
		showVigraha: vigrahaIsNew(e.vigraha, fsx, ps.map((p) => [p.part, p.role, p.meaning, p.note].join(" ")).join(" ")),
		use: usage(e, vibPart) || null,
		parts: ps,
	};
}

for (const line of fs.readFileSync(entriesPath, "utf8").split("\n")) {
	if (!line.trim()) continue;
	const d = JSON.parse(line);
	// ชื่อช่องแบบที่ API ส่งให้หน้าเว็บ (search_v2.php)
	const e = Object.assign({}, d, { word: d.headword, meaning: d.gloss_th, category: d.category_full, gender: d.gender_full });
	process.stdout.write(JSON.stringify({ data: d, expect: x(e) }) + "\n");
}
