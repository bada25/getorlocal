// Orlocal runs on Mac and Windows, but most visitors from videos are on a phone. There, the download
// buttons in the guides and on the download pages become "send this page to my computer".
// The email is written on their own phone and goes to themselves. We never see the address.
(function () {
  const script = document.currentScript;
  const clean = name => (name || '').replace(/[^\w.\-]/g, '').slice(0, 40);
  const params = new URLSearchParams(location.search);
  // Keep the partner's name so the sale is still credited after the switch to a computer
  let partner = clean(params.get('a') || params.get('ref'));
  try {
    if (partner) localStorage.setItem('orlocal_ref', partner);
    else partner = clean(localStorage.getItem('orlocal_ref'));
  } catch (e) {}

  const ua = navigator.userAgent;
  const phone = /iPhone|iPod|iPad|Android|Windows Phone/i.test(ua) || (/Macintosh/i.test(ua) && navigator.maxTouchPoints > 1) || location.hash === '#phone';
  const file = script.dataset.file; // only on the download pages
  if (!phone) {
    if (file) setTimeout(() => { location.href = file; }, 1000);
    return;
  }

  const link = location.origin + location.pathname + '?utm_source=phone' + (partner ? '&a=' + partner : '');
  const title = document.title.replace(/ \| Orlocal$/, '');
  const counted = name => { if (window.goatcounter && goatcounter.count) goatcounter.count({ path: name, title: name, event: true }); };

  const box = document.createElement('div');
  box.className = 'send-box';
  box.innerHTML = '<button type="button" class="buy">Send this page to my computer</button>'
    + '<div><a class="ghost">Email it to me</a><button type="button" class="ghost">Copy link</button></div>'
    + '<p class="small" role="status">Orlocal runs on Mac (macOS 13 or newer) and Windows 10 and 11, not on phones. Open this page on your computer to download it. The scan is free. Cleaning up is $19.99 once, plus tax where it applies.</p>';
  const [main, copyButton] = box.querySelectorAll('button');
  const mail = box.querySelector('a');
  const note = box.querySelector('p');
  const copy = () => Promise.resolve().then(() => navigator.clipboard.writeText(link))
    .then(() => { note.textContent = 'Link copied. Paste it in a message to yourself and open it on your computer.'; })
    .catch(() => { note.textContent = 'On your computer, go to getorlocal.com and press Download free.'; });
  mail.href = 'mailto:?subject=' + encodeURIComponent(title) + '&body=' + encodeURIComponent('Open this on your computer:\n\n' + link);
  mail.addEventListener('click', () => counted('send-to-pc-email'));
  copyButton.addEventListener('click', () => { counted('send-to-pc-copy'); copy(); });
  main.addEventListener('click', () => {
    counted('send-to-pc');
    // Instagram's in-app browser may have no share sheet, so fall back to copying the link
    if (navigator.share) navigator.share({ title, url: link }).catch(e => { if (e.name !== 'AbortError') copy(); });
    else copy();
  });

  if (file) {
    document.getElementById('starting').replaceWith(box);
    return;
  }
  const card = document.querySelector('.cta');
  if (!card) return;
  const buttons = [...card.querySelectorAll('a')].filter(a => /download\/(mac|windows)\/$/.test(a.getAttribute('href')));
  if (!buttons.length) return;
  buttons[0].closest('p').before(box);
  buttons.forEach(a => { const line = a.closest('p'); if (line) line.remove(); });
  // The card's own small print says the same as the box
  card.querySelectorAll(':scope > p.small').forEach(p => p.remove());
  const top = document.querySelector('.top .buy');
  if (top) {
    top.textContent = 'Get it on my computer';
    top.href = '#send';
    top.addEventListener('click', e => { e.preventDefault(); card.scrollIntoView({ block: 'end', behavior: 'smooth' }); });
  }
})();
