(async function () {
  const params = new URLSearchParams(location.search);
  const aesKeyB64 = params.get('k') || '';
  let username = sessionStorage.getItem('username') || '';
  let myResult = null;

  const $ = (id) => document.getElementById(id);
  const erroreEl = $('errore');

  let ws = null;
  let heartbeatInterval = null;
  let reconnectTimeout = null;
  let intentionallyClosed = false;

  function showSection(name) {
    ['registrazione', 'attesa', 'risultato'].forEach(s => {
      $(s).classList.toggle('hidden', s !== name);
    });
  }

  function renderWishlist(text) {
    const container = $('wishlist');
    container.innerHTML = '';
    const urlRe = /https?:\/\/[^\s]+/g;
    let last = 0;
    let m;
    while ((m = urlRe.exec(text)) !== null) {
      if (m.index > last) {
        container.appendChild(document.createTextNode(text.slice(last, m.index)));
      }
      const a = document.createElement('a');
      a.href = m[0];
      a.target = '_blank';
      a.rel = 'noopener';
      a.textContent = m[0];
      container.appendChild(a);
      last = m.index + m[0].length;
    }
    if (last < text.length) {
      container.appendChild(document.createTextNode(text.slice(last)));
    }
  }

  function showResult(payload) {
    myResult = payload;
    $('dest').textContent = payload.usernameDestinatario;
    renderWishlist(payload.listaDesideriDestinatario);
    showSection('risultato');
  }

  function renderPartecipanti(list) {
    const ul = $('partecipanti');
    ul.innerHTML = '';
    list.forEach(u => {
      const li = document.createElement('li');
      li.textContent = u;
      ul.appendChild(li);
    });
  }

  async function pollPartecipanti() {
    try {
      const resp = await fetch('/api/partecipanti');
      const j = await resp.json();
      renderPartecipanti(j.partecipanti);
      if (!j.sorteggioEseguito && username) showSection('attesa');
    } catch (e) {}
  }

function connectWS() {
  if (!username) return;
  const wsUrl = (location.protocol === 'https:' ? 'wss://' : 'ws://') + location.host + '/ws';
  ws = new WebSocket(wsUrl);

  ws.onopen = () => {
    ws.send(JSON.stringify({ type: 'identify', username }));
    ws.send(JSON.stringify({ type: 'request_result', username }));
    heartbeatInterval = setInterval(() => {
      if (ws && ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify({ type: 'ping' }));
      }
    }, 10000);
  };

  ws.onmessage = (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.type === 'partecipante_aggiunto') {
      renderPartecipanti(msg.partecipanti);
    } else if (msg.type === 'partecipante_rimosso') {
      renderPartecipanti(msg.partecipanti);
    } else if (msg.type === 'risultato') {
      showResult({
        usernameDestinatario: msg.usernameDestinatario,
        listaDesideriDestinatario: msg.listaDesideriDestinatario,
      });
    }
  };

  ws.onclose = () => {
    if (heartbeatInterval) {
      clearInterval(heartbeatInterval);
      heartbeatInterval = null;
    }
    if (intentionallyClosed) return;
    reconnectTimeout = setTimeout(() => {
      connectWS();
    }, 3000);
  };
}

  $('btn-fatto').onclick = async () => {
    const u = $('username').value.trim();
    const lista = $('lista').value;
    if (!u) { erroreEl.textContent = 'Inserisci uno username'; return; }
    try {
      const resp = await fetch('/api/join', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ username: u, listaDesideri: lista }),
      });
      if (resp.status === 409) { erroreEl.textContent = 'Username già in uso'; return; }
      if (!resp.ok) { erroreEl.textContent = 'Errore ' + resp.status; return; }
      username = u;
      sessionStorage.setItem('username', username);
      connectWS();
      await pollPartecipanti();
      showSection('attesa');
    } catch (e) {
      erroreEl.textContent = 'Errore di rete: ' + e.message;
    }
  };

  $('btn-png').onclick = () => {
    if (!myResult) return;
    const canvas = document.createElement('canvas');
    const ctx = canvas.getContext('2d');
    const lines = myResult.listaDesideriDestinatario.split('\n');
    const lineH = 24;
    canvas.width = 1200;
    canvas.height = 200 + lines.length * lineH;
    ctx.fillStyle = '#ffffff'; ctx.fillRect(0, 0, canvas.width, canvas.height);
    ctx.fillStyle = '#b71c1c'; ctx.font = 'bold 36px sans-serif';
    ctx.fillText('Babbo Natale segreto di: ' + myResult.usernameDestinatario, 40, 60);
    ctx.fillStyle = '#222'; ctx.font = '22px sans-serif';
    lines.forEach((l, i) => ctx.fillText(l, 40, 120 + i * lineH));
    const a = document.createElement('a');
    a.download = 'risultato.png';
    a.href = canvas.toDataURL('image/png');
    a.click();
  };

  $('btn-pdf').onclick = () => {
    if (!myResult) return;
    const { jsPDF } = window.jspdf;
    const doc = new jsPDF();
    doc.setFontSize(18);
    doc.text('Babbo Natale segreto di: ' + myResult.usernameDestinatario, 20, 30);
    doc.setFontSize(12);
    const lines = doc.splitTextToSize(myResult.listaDesideriDestinatario, 170);
    doc.text(lines, 20, 50);
    doc.save('risultato.pdf');
  };

  $('btn-esci').onclick = () => {
    intentionallyClosed = true;
    let remaining = 3;
    const btn = $('btn-esci');
    btn.disabled = true;
    btn.textContent = 'Esci (3)';
    const iv = setInterval(() => {
      remaining--;
      btn.textContent = 'Esci (' + remaining + ')';
      if (remaining <= 0) {
        clearInterval(iv);
        sessionStorage.removeItem('username');
        location.reload();
      }
    }, 1000);
  };

  if (aesKeyB64) {
    if (username) {
      connectWS();
      pollPartecipanti();
      showSection('attesa');
    } else {
      showSection('registrazione');
    }
  } else {
    document.getElementById('main').innerHTML =
      '<div class="card"><p class="err">Link non valido: manca la chiave.</p></div>';
  }
})();