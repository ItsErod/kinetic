window.WM = window.WM || {};

WM.detail = {
  render: function(root, detail, ui, handlers) {
    root.innerHTML = "";

    const container = WM.w.el('div', 'detail');
    root.appendChild(container);

    // Back button
    const backButton = WM.w.el('button', 'back', '< grid');
    backButton.addEventListener('click', () => handlers.onBack());
    container.appendChild(backButton);

    // Job list
    const jobList = WM.w.el('div', 'joblist');
    container.appendChild(jobList);

    detail.machine.jobs.forEach(job => {
      const jobRow = WM.w.el('div', 'jobrow' + (job.state === "running" ? ' running' : ''));
      jobList.appendChild(jobRow);

      const kindTag = WM.w.tag(job.kind);
      jobRow.appendChild(kindTag);

      const idEl = WM.w.el('span', 'id', job.id);
      jobRow.appendChild(idEl);

      const titleEl = WM.w.el('span', 'title', job.title);
      jobRow.appendChild(titleEl);

      const stateDot = WM.w.stateDot(job.state);
      jobRow.appendChild(stateDot);

      const actions = ['pause', 'resume', 'cancel', 'up', 'down', 'start'];
      actions.forEach(action => {
        const button = WM.w.el('button', 'jobbtn', action);
        button.disabled = !job.can[action];
        button.addEventListener('click', (event) => {
          event.stopPropagation();
          handlers.onControl({
            machine: detail.machine.id,
            lane: job.lane,
            job_id: job.id,
            action: action
          });
        });
        jobRow.appendChild(button);
      });
    });

    // Right side
    const rightSide = WM.w.el('div', 'right');
    container.appendChild(rightSide);

    // Preview
    const preview = WM.w.thumb(detail.preview_large, 'preview-large');
    rightSide.appendChild(preview);

    // Tabs
    const tabs = WM.w.el('div', 'tabs');
    rightSide.appendChild(tabs);

    const logTab = WM.w.el('button', 'tab' + (ui.tab === "log" ? ' active' : ''), 'Live log');
    logTab.addEventListener('click', () => handlers.onTab('log'));
    tabs.appendChild(logTab);

    const codeTab = WM.w.el('button', 'tab' + (ui.tab === "code" ? ' active' : ''), 'Code');
    codeTab.addEventListener('click', () => handlers.onTab('code'));
    tabs.appendChild(codeTab);

    // Log or Code panel
    const logOrCodePanel = WM.w.el('div', 'log-or-code');
    rightSide.appendChild(logOrCodePanel);

    if (ui.tab === "log") {
      if (WM.logpanel) {
        WM.logpanel.render(logOrCodePanel, detail.log, { follow: true, max: 200 });
      } else {
        logOrCodePanel.appendChild(WM.w.logLines(detail.log, 200));
      }
    } else if (ui.tab === "code") {
      const codePre = WM.w.el('pre', 'code');
      logOrCodePanel.appendChild(codePre);

      if (detail.code) {
        detail.code.text.split('\n').forEach(line => {
          const lineEl = WM.w.el('span', detail.code.is_diff && (line.startsWith('+') || line.startsWith('-')) ? 'diff-' + (line.startsWith('+') ? 'add' : 'del') : '');
          lineEl.textContent = line + '\n';
          codePre.appendChild(lineEl);
        });
      } else {
        const noCode = WM.w.el('span', '');
        noCode.textContent = 'no code yet';
        codePre.appendChild(noCode);
      }
    }

    // Hardware bar
    const hwBar = WM.w.el('div', 'hwbar');
    rightSide.appendChild(hwBar);
    hwBar.appendChild(WM.w.hw(detail.machine.hw));
  }
};
