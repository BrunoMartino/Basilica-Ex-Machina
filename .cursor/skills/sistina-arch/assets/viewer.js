/* Sistina Arch viewer: binds authored SVG nodes and steppers to the page data. Inlined by scripts/build.sh. */
(function () {
  "use strict";
  var src = document.getElementById("sistina-data");
  var DATA = src ? JSON.parse(src.textContent) : {};
  var LABELS = DATA.labels || {};

  function label(key, fallback) { return LABELS[key] || fallback; }
  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  function list(items) {
    var ul = el("ul");
    (items || []).forEach(function (x) { ul.appendChild(el("li", "", x)); });
    return ul;
  }
  function tags(items) {
    var row = el("div", "tag-row");
    items.forEach(function (x, i) { row.appendChild(el("span", i === 0 ? "tag pattern" : "tag", x)); });
    return row;
  }

  /* Diagrams: svg[data-detail="<aside id>"] shows DATA.nodes[data-k] and lights the wires of the selected node. */
  document.querySelectorAll("svg[data-detail]").forEach(function (svg) {
    var pane = document.getElementById(svg.getAttribute("data-detail"));
    var nodes = svg.querySelectorAll(".node");
    if (!pane || !nodes.length) return;

    function show(k, quiet) {
      var d = (DATA.nodes || {})[k];
      if (!d) return;
      nodes.forEach(function (n) {
        var on = n.getAttribute("data-k") === k;
        n.classList.toggle("is-active", on);
        n.setAttribute("aria-pressed", on ? "true" : "false");
      });
      if (!quiet) {
        svg.querySelectorAll("[data-from]").forEach(function (w) {
          var on = w.getAttribute("data-from") === k || w.getAttribute("data-to") === k;
          w.classList.toggle("is-on", on);
          w.classList.toggle("is-dim", !on);
        });
      }
      pane.textContent = "";
      pane.appendChild(el("span", "eyebrow", d.kind || label("selected", "Selected")));
      pane.appendChild(el("h3", "", d.title || k));
      if (d.tags && d.tags.length) pane.appendChild(tags(d.tags));
      if (d.role) pane.appendChild(el("p", "", d.role));
      if (d.facts && d.facts.length) pane.appendChild(list(d.facts));
      if (d.path) pane.appendChild(el("p", "hint mono", d.path));
    }

    nodes.forEach(function (n) {
      var k = n.getAttribute("data-k");
      n.addEventListener("click", function () { show(k); });
      n.addEventListener("keydown", function (e) {
        if (e.key === "Enter" || e.key === " ") { e.preventDefault(); show(k); }
      });
    });
    show(svg.getAttribute("data-start") || nodes[0].getAttribute("data-k"), true);
  });

  /* Steppers: .stepper[data-flow="<key>"] walks DATA.flows[key]. */
  document.querySelectorAll(".stepper[data-flow]").forEach(function (root) {
    var steps = (DATA.flows || {})[root.getAttribute("data-flow")] || [];
    var ol = root.querySelector(".steps");
    var card = root.querySelector(".step-card");
    var cur = 0;
    if (!ol || !card || !steps.length) return;

    function num(i) { return String(i + 1).padStart(2, "0"); }
    function col(title, items) {
      var d = el("div");
      d.appendChild(el("h4", "", title));
      d.appendChild(list(items));
      return d;
    }
    function nav(text, cls, to, off) {
      var b = el("button", cls, text);
      b.type = "button";
      b.disabled = off;
      b.addEventListener("click", function () {
        show(to);
        var again = card.querySelector("." + cls.split(" ").join("."));
        (again && !again.disabled ? again : ol.querySelector('[aria-current="step"]')).focus();
      });
      return b;
    }
    function show(i) {
      cur = Math.max(0, Math.min(steps.length - 1, i));
      var s = steps[cur];
      ol.querySelectorAll("button").forEach(function (b, j) {
        if (j === cur) b.setAttribute("aria-current", "step"); else b.removeAttribute("aria-current");
      });
      card.textContent = "";
      var head = el("div", "head");
      var title = el("div", "title");
      title.appendChild(el("span", "num", num(cur)));
      title.appendChild(el("h3", "", s.t));
      head.appendChild(title);
      if (s.tags && s.tags.length) head.appendChild(tags(s.tags));
      card.appendChild(head);
      if (s.code) card.appendChild(el("pre", "code", s.code));
      var cols = el("div", "cols");
      if (s.what && s.what.length) cols.appendChild(col(label("what", "What happens"), s.what));
      if (s.watch && s.watch.length) cols.appendChild(col(label("watch", "Watch for"), s.watch));
      if (cols.childNodes.length) card.appendChild(cols);
      if (s.path) card.appendChild(el("p", "hint mono", s.path));
      var bar = el("div", "step-nav");
      bar.appendChild(nav(label("prev", "← Previous"), "btn", cur - 1, cur === 0));
      bar.appendChild(nav(label("next", "Next →"), "btn primary", cur + 1, cur === steps.length - 1));
      bar.appendChild(el("span", "hint", (cur + 1) + " / " + steps.length));
      card.appendChild(bar);
    }

    steps.forEach(function (s, i) {
      var li = el("li");
      var b = el("button");
      b.type = "button";
      b.appendChild(el("span", "n", num(i)));
      b.appendChild(el("span", "", s.t));
      b.addEventListener("click", function () { show(i); });
      li.appendChild(b);
      ol.appendChild(li);
    });
    root.addEventListener("keydown", function (e) {
      var step = e.key === "ArrowRight" || e.key === "ArrowDown" ? 1 : e.key === "ArrowLeft" || e.key === "ArrowUp" ? -1 : 0;
      if (!step) return;
      e.preventDefault();
      show(cur + step);
      ol.querySelector('[aria-current="step"]').focus();
    });
    show(0);
  });
})();
