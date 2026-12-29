/* Generic "what does this do / what's the recommended value" help engine.
   Works on any page: give a field's label a .help-badge button with
   data-for="<id>", and put the explanation in a .help-detail element
   with that id (hidden by default, expands in place — no absolute
   positioning, so it never gets clipped by a panel's rounded-corner
   overflow:hidden). No framework dependency. */
(function () {
  function toggle(panel) {
    var open = panel.classList.contains('open');
    if (open) {
      panel.classList.remove('open');
    } else {
      panel.classList.add('open');
    }
  }

  document.addEventListener('click', function (e) {
    var badge = e.target.closest ? e.target.closest('.help-badge') : null;
    if (!badge) return;
    e.preventDefault();
    var id = badge.getAttribute('data-for');
    var panel = id ? document.getElementById(id) : null;
    if (panel) {
      toggle(panel);
      badge.setAttribute('aria-expanded', panel.classList.contains('open') ? 'true' : 'false');
    }
  });

  // Soften the hard cut between pages: each settings page the sidebar
  // loads (in this firmware's iframe-per-section layout) fades its own
  // body in on load, instead of popping in instantly.
  function fadeInBody() {
    var b = document.body;
    if (!b) return;
    b.style.opacity = '0';
    b.style.transition = 'opacity .18s ease';
    requestAnimationFrame(function () {
      requestAnimationFrame(function () {
        b.style.opacity = '1';
      });
    });
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', fadeInBody);
  } else {
    fadeInBody();
  }
})();
