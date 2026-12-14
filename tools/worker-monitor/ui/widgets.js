window.WM = window.WM || {};

WM.w = {
  // Create an element with optional class and text content
  el: function(tag, cls, text) {
    const elem = document.createElement(tag);
    if (cls) elem.className = cls;
    if (text) elem.textContent = text;
    return elem;
  },

  // Create a tag element with a specific kind
  tag: function(kind) {
    const elem = this.el('span', 'tag');
    elem.classList.add(`tag-${kind.toLowerCase()}`);
    elem.textContent = kind.toUpperCase();
    return elem;
  },

  // Create a progress bar element
  bar: function(progress) {
    const bar = this.el('div', 'bar');
    if (progress === null) {
      bar.classList.add('indeterminate');
    } else {
      const fill = this.el('div', 'bar-fill');
      fill.style.width = `${Math.round(progress * 100)}%`;
      bar.appendChild(fill);
    }
    return bar;
  },

  // Create a meter element with label, percentage, and text
  meter: function(label, pct, text) {
    const meter = this.el('div', 'meter');
    const labelEl = this.el('span', 'label', label + ': ');
    meter.appendChild(labelEl);

    const track = this.el('div', 'track');
    const fill = this.el('div', 'fill');
    if (pct !== null) {
      fill.style.width = `${Math.min(Math.max(pct * 100, 0), 100)}%`;
    } else {
      fill.style.width = '0%';
    }
    track.appendChild(fill);
    meter.appendChild(track);

    const textEl = this.el('span', 'text', pct !== null ? text : '--');
    meter.appendChild(textEl);
    return meter;
  },

  // Create hardware meters for CPU, GPU, VRAM, and RAM
  hw: function(hw) {
    const container = this.el('div', 'hw');

    const cpuMeter = this.meter('CPU', hw.cpu, hw.cpu !== null ? `${hw.cpu}%` : '--');
    container.appendChild(cpuMeter);

    const gpuMeter = this.meter('GPU', hw.gpu, hw.gpu !== null ? `${hw.gpu}%` : '--');
    container.appendChild(gpuMeter);

    const vramMeter = this.meter('VRAM', 
      hw.vram_used_mb && hw.vram_total_mb ? hw.vram_used_mb / hw.vram_total_mb : null,
      hw.vram_used_mb && hw.vram_total_mb ? `${(hw.vram_used_mb / 1024).toFixed(1)}/${(hw.vram_total_mb / 1024).toFixed(1)}G` : '--'
    );
    container.appendChild(vramMeter);

    const ramMeter = this.meter('RAM', 
      hw.ram_used_mb && hw.ram_total_mb ? hw.ram_used_mb / hw.ram_total_mb : null,
      hw.ram_used_mb && hw.ram_total_mb ? `${(hw.ram_used_mb / 1024).toFixed(1)}/${(hw.ram_total_mb / 1024).toFixed(1)}G` : '--'
    );
    container.appendChild(ramMeter);

    return container;
  },

  // Create a pre element with log lines
  logLines: function(lines, n) {
    const pre = this.el('pre', 'log');
    pre.textContent = lines.slice(-n).join('\n');
    return pre;
  },

  // Create a thumbnail image or empty placeholder
  thumb: function(preview, cls) {
    if (preview) {
      const img = this.el('img', `thumb ${cls}`);
      img.src = preview.data_url;
      img.title = preview.label;
      return img;
    } else {
      const div = this.el('div', `thumb-empty ${cls}`);
      div.textContent = 'no preview';
      return div;
    }
  },

  // Create a state dot element
  stateDot: function(state) {
    const dot = this.el('span', `dot dot-${state.toLowerCase()}`);
    dot.title = state.toUpperCase();
    return dot;
  }
};
