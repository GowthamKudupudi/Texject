/* Texject grammar for Highlight.js. Explicit fences only; no autodetection. */
(function () {
	"use strict";
	if (!window.hljs) return;

	window.hljs.registerLanguage("texject", function (h) {
		return {
			name: "Texject",
			aliases: ["txj"],
			disableAutodetect: true,
			contains: [
				{
					scope: "comment",
					match: /(?:"#(?:\\.|[^"\\])*"|#[\w.-]+)(?=\s*:)/
				},
				{
					scope: "attr",
					match:
						/(?:"(?:\\.|[^"\\])*"|[A-Za-z_][\w.-]*)(?=\s*:(?!\/\/))/
				},
				{
					scope: "string",
					begin: /"/,
					end: /"/,
					contains: [h.BACKSLASH_ESCAPE]
				},
				{
					scope: "link",
					match: /[A-Za-z][\w+.-]*:\/\/[^\s,}\]|]+/
				},
				{
					scope: "literal",
					match: /\b(?:true|false|null|delete)\b/
				},
				{
					scope: "number",
					match: /[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?/
				},
				{scope: "variable", match: /[A-Za-z_][\w.-]*/},
				{scope: "inheritance", match: /\|/},
				{scope: "operator", match: /[?^!*]/},
				{scope: "punctuation", match: /[{}\[\](),:]/}
			]
		};
	});
})();
