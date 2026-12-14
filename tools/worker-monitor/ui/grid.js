window.WM = window.WM || {};

WM.grid = {
  render: function(root, snapshot, onOpen) {
    // Clear existing content
    while (root.firstChild) {
      root.removeChild(root.firstChild);
    }

    // Create grid container
    const grid = WM.w.el('div', 'grid');
    root.appendChild(grid);

    // Render each machine cell
    snapshot.machines.forEach(machine => {
      const cell = WM.w.el('div', `cell ${machine.state === 'offline' || machine.state === 'paused' ? 'dim' : ''}`);
      cell.addEventListener('click', () => onOpen(machine.id));

      // State dot, name, and reason
      const headRow = WM.w.el('div', 'cell-head');
      headRow.appendChild(WM.w.stateDot(machine.state));
      headRow.appendChild(WM.w.el('span', '', machine.name));
      if (machine.state_reason) {
        const reasonSpan = WM.w.el('span', 'dim', machine.state_reason);
        headRow.appendChild(reasonSpan);
      }
      cell.appendChild(headRow);

      // Current job info
      const jobRow = WM.w.el('div', 'cell-job');
      if (machine.current) {
        jobRow.appendChild(WM.w.tag(machine.current.kind));
        jobRow.appendChild(WM.w.el('span', '', `${machine.current.id}: ${machine.current.title}`));
      } else {
        jobRow.appendChild(WM.w.el('span', '', 'idle'));
      }
      cell.appendChild(jobRow);

      // Thumbnail
      cell.appendChild(WM.w.thumb(machine.preview, "thumb"));

      // Progress bar
      cell.appendChild(WM.w.bar(machine.current ? machine.current.progress : 0));

      // Hardware meters
      cell.appendChild(WM.w.hw(machine.hw));

      // Log lines
      cell.appendChild(WM.w.logLines(machine.log_tail, 4));

      // Queued count
      const queuedLine = WM.w.el('div', 'dim', `queued ${machine.queued}`);
      cell.appendChild(queuedLine);

      grid.appendChild(cell);
    });
  }
};
