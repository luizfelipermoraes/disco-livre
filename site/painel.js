// O painel do app, refeito para a página: mapa, pastas, limpeza e ajustes, com um disco inventado.
(() => {
  // o endereço workers.dev também abre em http
  if (location.protocol === 'http:' && location.hostname.endsWith('.workers.dev')) { location.replace('https:' + location.href.slice(5)); return; }
  const $ = (s, r = document) => r.querySelector(s);
  const parado = matchMedia('(prefers-reduced-motion: reduce)');
  const palco = $('.palco'), painel = $('#painel'), aviso = $('#aviso');
  const L = 312, A = 240, VAO = 3, TOTAL = 494;

  const disco = () => [
    ['Filmes', 121.6, [['Viagem', 48.2], ['Casamento', 31.5], ['Aniversário', 17.4], ['Curtas', 12.3], ['Outros', 12.2]]],
    ['Biblioteca', 88.4, [['Caches', 21.8], ['Xcode', 18.6], ['Mensagens', 14.2], ['Mail', 9.4], ['Spotify', 6.1], ['Outros', 18.3]]],
    ['Aplicativos', 73.9, [['Xcode', 14.8], ['Logic Pro', 9.2], ['Photoshop', 6.7], ['DaVinci', 6.1], ['Final Cut Pro', 5.4], ['Lightroom', 3.3], ['Outros', 28.4]]],
    ['Imagens', 52.3, [['Fototeca', 38.6], ['Lightroom', 8.2], ['Capturas', 2.4], ['Outros', 3.1]]],
    ['Downloads', 31.7, [['Vídeos', 14.6], ['Zips', 7.9], ['Instaladores', 3.2], ['Outros', 6]]],
    ['macOS', 24.9], ['Outros', 33],
  ].map(([nome, gb, dentro]) => ({ nome, gb, dentro: dentro?.map(([nome, gb]) => ({ nome, gb })) }));
  const lixo = () => [
    { nome: 'Camera Raw', gb: 8, sim: true }, { nome: 'Xcode', gb: 4.6, sim: true }, { nome: 'Instaladores', gb: 3.2, em: 'Downloads', de: 'Instaladores' },
    { nome: 'Chrome', gb: 2.4, sim: true }, { nome: 'Spotify', gb: 1.4, uso: true }, { nome: 'npm', gb: 1.1, sim: true }, { nome: 'Logs', gb: .6, sim: true },
  ];
  const e = { disco: disco(), lixo: lixo(), tela: 'disco', limpo: false, meta: 30, avisar: true, sozinho: false, abrir: true };

  const gb = v => v >= .95 ? v.toFixed(1).replace('.', ',') + ' GB' : Math.round(v * 1000 / 10) * 10 + ' MB';
  const num = v => v.toFixed(1).replace('.', ',');
  const livre = () => TOTAL - e.disco.reduce((s, f) => s + f.gb, 0);
  const marcado = () => e.lixo.filter(g => g.sim).reduce((s, g) => s + g.gb, 0);
  const espera = ms => new Promise(r => setTimeout(r, parado.matches ? ms / 3 : ms));

  // ── a mesma disposição do app (app/Mapa.swift) ──
  const tela = document.createElement('canvas').getContext('2d');
  const mede = (t, peso) => { tela.font = `${peso} 11px -apple-system, system-ui, sans-serif`; return Math.ceil(tela.measureText(t).width); };
  const peca = (f, marca) => {
    const l = Math.max(Math.min(mede(f.nome, 500), 72) + (f.dentro ? 12 : 0), mede(gb(f.gb), 400)) + 24;
    return { peso: f.gb, larg: l, baixo: l + (marca ? 21 : 0) };
  };
  function repartir(pesos, min, total) {
    const vaga = total - VAO * (pesos.length - 1), fixo = new Set();
    if (min.reduce((a, b) => a + b, 0) > vaga) return null;
    for (;;) {
      const resto = vaga - [...fixo].reduce((s, i) => s + min[i], 0);
      const soma = pesos.reduce((s, p, i) => fixo.has(i) ? s : s + p, 0) || 1e-9;
      const t = pesos.map((p, i) => fixo.has(i) ? min[i] : resto * p / soma);
      const i = t.findIndex((v, i) => !fixo.has(i) && v < min[i]);
      if (i >= 0) { fixo.add(i); continue; }
      const r = t.map(Math.round);
      r[r.indexOf(Math.max(...r))] += vaga - r.reduce((a, b) => a + b, 0);
      return r;
    }
  }
  const cortes = (n, k) => n === 0 ? [[]] : k === 0 ? [] :
    Array.from({ length: Math.min(n, 5) }, (_, i) => i + 1).flatMap(q => cortes(n - q, k - 1).map(c => [q, ...c]));
  function montar(p, colunas) {
    let i = 0; const alturas = [], pesos = [], min = [];
    for (const q of colunas) {
      const c = p.slice(i, i += q), h = repartir(c.map(x => x.peso), c.map(() => 44), A);
      if (!h) return null;
      alturas.push(h); pesos.push(c.reduce((s, x) => s + x.peso, 0));
      min.push(Math.max(...c.map((x, j) => h[j] < 62 ? x.baixo : x.larg)));
    }
    const larguras = repartir(pesos, min, L);
    if (!larguras) return null;
    const r = []; let x = 0;
    larguras.forEach((l, j) => { let y = 0; for (const h of alturas[j]) { r.push({ x, y, l, a: h }); y += h + VAO; } x += l + VAO; });
    return r;
  }
  function dispor(p, sozinha) {
    const n = p.length - (sozinha && p.length > 1 ? 1 : 0), total = p.reduce((s, x) => s + x.peso, 0);
    let melhor = null, menor = Infinity;
    for (const c of cortes(n, 4)) {
      const r = montar(p, n < p.length ? [...c, 1] : c);
      if (!r) continue;
      const custo = r.reduce((s, q, i) => {
        const ideal = p[i].peso / total;
        return s + Math.abs(q.l * q.a / (L * A) - ideal) * 2.5 + (.4 * ideal + .6 / r.length) * Math.abs(Math.log(q.l / q.a / 1.25)) * .5;
      }, 0);
      if (custo < menor) { menor = custo; melhor = r; }
    }
    return melhor || [];
  }
  const cantos = q => [[q.x < 1, q.y < 1], [q.x + q.l > L - 1, q.y < 1], [q.x + q.l > L - 1, q.y + q.a > A - 1], [q.x < 1, q.y + q.a > A - 1]]
    .map(([a, b]) => (a && b ? 14 : 4) + 'px').join(' ');
  const lugar = (n, q) => Object.assign(n.style, { left: q.x + 'px', top: q.y + 'px', width: q.l + 'px', height: q.a + 'px', borderRadius: cantos(q) });

  // ── peças ──
  const cria = (tag, classe, html = '', acao) => {
    const n = document.createElement(tag);
    n.className = classe; n.innerHTML = html;
    if (tag === 'button') n.type = 'button';
    if (acao) n.addEventListener('click', acao);
    return n;
  };
  const SVG = {
    voltar: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg>',
    medir: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M21 12a9 9 0 1 1-2.64-6.36L21 8M21 3v5h-5"/></svg>',
    ajustes: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/></svg>',
    seta: '<svg class="seta" viewBox="0 0 24 24" aria-hidden="true"><path d="M8 4l8 8-8 8"/></svg>',
  };
  const redondo = (icone, nome, acao, cheio) => {
    const b = cria('button', 'redondo' + (cheio ? ' cheio' : ''), SVG[icone], acao);
    b.title = nome; b.setAttribute('aria-label', nome);
    return b;
  };
  const fim = n => (n.classList.add('fim'), n);

  const mapa = cria('div', 'p-mapa');
  let topo, pe;
  function faixas(t, p, de = 10) {
    topo?.remove(); pe?.remove();
    topo = cria('div', 'p-topo entra'); topo.style.setProperty('--de', de + 'px'); topo.append(...t);
    pe = cria('div', 'p-pe'); pe.append(...p);
    painel.prepend(topo); painel.append(pe);
  }
  const titulo = t => cria('h4', '', t);
  const foco = () => { if (painel.contains(document.activeElement) || document.activeElement === document.body) topo.querySelector('button')?.focus({ preventScroll: true }); };

  const nivel = (gb, meta) => gb >= meta ? 'normal' : gb * 2 >= meta ? 'abaixo' : 'critico';

  // ── mapa ──
  function camada(fatias, surge) {
    const c = cria('div', 'camada'), maior = Math.max(...fatias.filter(f => f.nome !== 'Outros').map(f => f.gb));
    dispor(fatias.map(f => peca(f)), fatias.at(-1).nome === 'Outros').forEach((q, i) => {
      const f = fatias[i], p = f.gb / maior;
      const n = cria(f.dentro ? 'button' : 'div', 'q' + (surge ? ' surge' : ''), `<b>${f.nome}</b>${gb(f.gb)}${f.dentro ? SVG.seta : ''}`, f.dentro && (() => abrir(f, q)));
      n.style.background = `var(--${f.nome === 'Outros' ? 'outros' : p >= .6 ? 'pesado' : p >= .35 ? 'medio' : 'leve'})`;
      n.style.setProperty('--i', i); n.dataset.nome = f.nome;
      lugar(n, q); c.append(n);
    });
    return c;
  }
  function verDisco({ surge = false, de = -10, ganho = 0 } = {}) {
    e.tela = 'disco'; painel.style.height = '';
    const n = nivel(livre(), e.meta), baixo = n !== 'normal', t = cria('div', 'livre ' + n, `<b>${num(livre())}</b>GB livres`);
    const limpar = e.limpo ? cria('button', 'capsula', 'Recomeçar', recomecar) : cria('button', 'capsula sai', `Limpar ${gb(marcado())}…`, verLimpeza);
    if (!e.limpo && !marcado()) limpar.textContent = 'Limpar…';
    faixas([t, fim(cria('span', '', ganho ? '+' + gb(ganho) : baixo ? `Meta ${e.meta} GB` : `de ${TOTAL} GB`))],
      [redondo('ajustes', 'Ajustes', verAjustes), redondo('medir', 'Medir de novo', medir), fim(limpar)], de);
    mapa.replaceChildren(camada(e.disco, surge));
  }
  function medir() {
    verDisco({ surge: true, de: 0 });
    const b = $('[title="Medir de novo"]', pe); b.classList.add('gira'); b.focus({ preventScroll: true });
  }
  function recomecar() { e.disco = disco(); e.lixo = lixo(); e.limpo = false; verDisco({ surge: true, de: 0 }); foco(); }

  // O bloco clicado cresce até virar o mapa; ao voltar, encolhe para o lugar de onde saiu.
  const recorte = q => `inset(${q.y}px ${L - q.x - q.l}px ${A - q.y - q.a}px ${q.x}px round 4px)`;
  const mola = { duration: 340, easing: 'cubic-bezier(.22, 1, .36, 1)' };
  const cheio = 'inset(0 round 14px)';
  function abrir(f, q) {
    e.tela = 'pasta';
    const c = camada(f.dentro), fundo = mapa.firstChild;
    const voltar = () => {
      verDisco();
      mapa.append(c);
      const some = () => c.remove();
      if (parado.matches) some(); else c.animate([{ clipPath: cheio, opacity: 1 }, { opacity: 1, offset: .5 }, { clipPath: recorte(q), opacity: 0 }], { ...mola, fill: 'forwards' }).finished.then(some, some);
      $(`[data-nome="${f.nome}"]`, mapa)?.focus({ preventScroll: true });
    };
    e.voltar = voltar;
    fundo.inert = true; mapa.append(c);
    faixas([redondo('voltar', 'Voltar', voltar, true), titulo(f.nome), fim(cria('span', '', gb(f.gb)))], []);
    if (parado.matches) fundo.remove(); else c.animate([{ clipPath: recorte(q) }, { clipPath: cheio }], mola).finished.then(() => fundo.remove(), () => {});
    topo.querySelector('button').focus({ preventScroll: true });
  }

  // ── limpeza ──
  function verLimpeza() {
    e.tela = 'limpeza'; e.voltar = () => { verDisco(); $('.fim', pe).focus({ preventScroll: true }); };
    const c = cria('div', 'camada'), botao = cria('button', 'capsula sai', '', limpar);
    const rotulo = () => { const m = marcado(); botao.textContent = m ? `Limpar ${gb(m)}` : 'Limpar'; botao.disabled = !m; };
    e.pecas = dispor(e.lixo.map(g => peca(g, !g.uso)), false).map((q, i) => {
      const g = e.lixo[i];
      const n = cria('button', 'q l' + (g.sim ? ' sim' : '') + (g.uso ? ' uso' : ''),
        `<b>${g.nome}</b>${g.uso ? 'Aberto' : gb(g.gb)}` + (g.uso ? '' : `<svg class="ok${q.a < 62 ? ' meio' : ''}" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9.3"/><path d="M5.9 10.4l2.8 2.9 5.3-6.6"/></svg>`),
        () => { g.sim = !g.sim; n.classList.toggle('sim', g.sim); n.setAttribute('aria-pressed', g.sim); rotulo(); });
      if (g.uso) { n.disabled = true; n.title = 'Feche o app para limpar'; } else n.setAttribute('aria-pressed', !!g.sim);
      lugar(n, q); c.append(n);
      return { g, n, q };
    });
    rotulo();
    faixas([redondo('voltar', 'Voltar', e.voltar, true), titulo('Limpeza')], [fim(botao)]);
    mapa.replaceChildren(c); topo.querySelector('button').focus({ preventScroll: true });
  }
  async function limpar() {
    e.tela = 'limpando';
    const total = marcado(), conta = cria('span', '', `0 de ${gb(total)}`);
    let feito = 0, parar = false;
    const t = titulo('Limpando'); t.style.marginLeft = '12px';
    faixas([t, fim(conta)], [fim(cria('button', 'capsula', 'Parar', () => { parar = true; }))], 0);
    $('button', pe).focus({ preventScroll: true });
    e.pecas.forEach(p => { p.n.disabled = true; });
    for (const { g, n, q } of e.pecas) {
      if (!g.sim) continue;
      n.classList.add('agora'); await espera(420); n.classList.remove('agora');
      if (parar) break;
      const b = cria('div', 'poco'); lugar(b, q); n.before(b); n.classList.add('foi');
      feito += g.gb; g.foi = true; conta.textContent = `${num(feito)} de ${gb(total)}`;
      const pasta = e.disco.find(f => f.nome === (g.em || 'Biblioteca')), item = pasta.dentro.find(f => f.nome === (g.de || 'Caches'));
      pasta.gb -= g.gb; item.gb -= g.gb;
      if (item.gb < .05) pasta.dentro.splice(pasta.dentro.indexOf(item), 1);
      await espera(140);
    }
    await espera(260);
    const ordem = l => l.sort((a, b) => (a.nome === 'Outros') - (b.nome === 'Outros') || b.gb - a.gb);
    ordem(e.disco); e.disco.forEach(f => f.dentro && ordem(f.dentro));
    e.lixo = e.lixo.filter(g => !g.foi); e.limpo = !e.lixo.some(g => g.sim);
    const comFoco = painel.contains(document.activeElement);
    verDisco({ surge: true, de: 0, ganho: feito });
    if (comFoco) $('.fim', pe).focus({ preventScroll: true });
    if (feito) aviso.textContent = `${gb(feito)} liberados. Agora há ${num(livre())} GB livres.`;
  }

  // ── ajustes ──
  function verAjustes() {
    e.tela = 'ajustes'; painel.style.height = '230px';
    e.voltar = () => { verDisco(); $('.redondo', pe).focus({ preventScroll: true }); };
    const a = cria('div', 'ajustes'), meta = cria('div', '', 'Meta de espaço livre'), passo = cria('span', 'passo'), v = cria('span', '', e.meta + ' GB');
    const muda = d => () => { e.meta = Math.min(200, Math.max(10, e.meta + d)); v.textContent = e.meta + ' GB'; };
    const menos = cria('button', '', '−', muda(-10)), mais = cria('button', '', '+', muda(10));
    menos.setAttribute('aria-label', 'Diminuir a meta'); mais.setAttribute('aria-label', 'Aumentar a meta');
    passo.append(menos, v, mais); meta.append(passo); a.append(meta);
    for (const [k, nome] of [['avisar', 'Avisar abaixo da meta'], ['sozinho', 'Limpar abaixo da meta'], ['abrir', 'Abrir com o Mac']]) {
      const b = cria('button', '', nome + '<span class="chave"></span>', () => { e[k] = !e[k]; b.setAttribute('aria-checked', e[k]); });
      b.setAttribute('role', 'switch'); b.setAttribute('aria-checked', e[k]); a.append(b);
    }
    const c = cria('div', 'camada'); c.append(a);
    faixas([redondo('voltar', 'Voltar', e.voltar, true), titulo('Ajustes')], []);
    mapa.replaceChildren(c); topo.querySelector('button').focus({ preventScroll: true });
  }

  // ── o resto da página ──
  painel.addEventListener('keydown', ev => { if (ev.key === 'Escape' && !['disco', 'limpando'].includes(e.tela)) e.voltar(); });
  painel.append(mapa);
  verDisco({ surge: true, de: 0 });
  new ResizeObserver(([{ contentRect: r }]) => {
    const rem = parseFloat(getComputedStyle(document.documentElement).fontSize), l = r.width + 2 * parseFloat(getComputedStyle($('.bloco-livre')).paddingLeft), a = $('.bloco-livre').clientHeight;
    palco.style.setProperty('--k', Math.min(2.6, (l - 2 * rem) / 340, (a - (l < 480 ? 5 : 8) * rem) / 352));
  }).observe($('.bloco-livre'));

  // ── o mapa da limpeza ──
  const blocos = [...document.querySelectorAll('.limpeza button')];
  blocos.forEach(b => b.addEventListener('click', () => {
    b.setAttribute('aria-pressed', b.getAttribute('aria-pressed') !== 'true');
    $('#soma').textContent = num(blocos.reduce((s, b) => s + (b.getAttribute('aria-pressed') === 'true' ? +b.dataset.gb : 0), 0)) + ' GB';
  }));

  // ── a meta ──
  let limite = 30;
  document.querySelectorAll('.meta .passo button').forEach((b, i) => b.addEventListener('click', () => {
    limite = Math.min(50, Math.max(10, limite + (i ? 10 : -10)));
    $('#meta').textContent = limite + ' GB';
    $('.na-barra').dataset.nivel = nivel(24, limite);
    $('.dia').style.setProperty('--limite', limite); $('.limite b').textContent = limite + ' GB';
    document.querySelectorAll('.dia i').forEach(n => n.classList.toggle('baixo', +n.dataset.gb < limite));
  }));

  let volta;
  $('#copiar').addEventListener('click', async () => {
    const s = $('#copiar span');
    try { await navigator.clipboard.writeText($('#linha').textContent); s.textContent = 'Copiado'; aviso.textContent = 'Linha copiada'; }
    catch { getSelection().selectAllChildren($('#linha')); s.textContent = 'Use ⌘C'; }
    clearTimeout(volta); volta = setTimeout(() => { s.textContent = 'Copiar'; }, 1800);
  });
})();
