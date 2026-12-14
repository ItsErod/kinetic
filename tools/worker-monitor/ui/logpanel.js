window.WM = window.WM || {};

WM.logpanel = {
  // Render the log panel with given lines and options
  render: function(container, lines, opts) {
    const { follow = true, max = 200 } = opts;
    
    // Check if the container was scrolled to the bottom
    const wasAtBottom = (container.scrollTop + container.clientHeight >= container.scrollHeight - 4);

    // Clear the container
    container.innerHTML = "";

    // Append each line as a div.logline
    lines.slice(-max).forEach(line => {
      const logLine = document.createElement('div');
      logLine.className = 'logline';
      if (/\b(error|fail|FAIL)\b/.test(line)) {
        logLine.classList.add('logline-err');
      } else if (/\b(pass|done|DONE)\b/.test(line)) {
        logLine.classList.add('logline-ok');
      } else if (/\blimit\b/.test(line)) {
        logLine.classList.add('logline-warn');
      }
      logLine.textContent = line;
      container.appendChild(logLine);
    });

    // If follow is true and was at the bottom, scroll to the bottom
    if (follow && wasAtBottom) {
      container.scrollTop = container.scrollHeight;
    }

    // Track whether the container was rendered
    container.dataset.rendered = 'true';

    return container;
  },

  // CSS rules for log lines
  css: `
    .logline {
      white-space: pre-wrap;
      word-break: break-all;
      padding: 2px 0;
    }
    .logline-err {
      color: #e0303a;
    }
    .logline-ok {
      color: #3ccf6e;
    }
    .logline-warn {
      color: #e5a33b;
    }
  `
};

// Inject the CSS rules on first load
if (!document.querySelector('style[data-logpanel-css]')) {
  const style = document.createElement('style');
  style.textContent = WM.logpanel.css;
  style.setAttribute('data-logpanel-css', 'true');
  document.head.appendChild(style);
}
