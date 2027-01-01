const navToggle = document.querySelector('[data-nav-toggle]');
const nav = document.querySelector('[data-nav]');
const navLabel = navToggle?.querySelector('.sr-only');
const englishPage = document.documentElement.lang === 'en';
const setNavOpen = (open) => {
  navToggle?.setAttribute('aria-expanded', String(open));
  nav?.classList.toggle('is-open', open);
  if (navLabel) navLabel.textContent = englishPage
    ? (open ? 'Close menu' : 'Open menu')
    : (open ? '메뉴 닫기' : '메뉴 열기');
};

navToggle?.addEventListener('click', () => {
  const open = navToggle.getAttribute('aria-expanded') === 'true';
  setNavOpen(!open);
});

nav?.querySelectorAll('a').forEach((link) => {
  link.addEventListener('click', () => {
    setNavOpen(false);
  });
});

document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && navToggle?.getAttribute('aria-expanded') === 'true') {
    setNavOpen(false);
    navToggle.focus();
  }
});

// Long project pages: list the sections under the hero so readers can jump.
const caseSections = [...document.querySelectorAll('.case-section')];
// A page that already carries its own jump links keeps those instead.
if (caseSections.length >= 3 && !document.querySelector('.case-section-nav')) {
  const toc = document.createElement('nav');
  toc.className = 'case-toc section-shell';
  toc.setAttribute('aria-label', englishPage ? 'Sections' : '목차');
  const tocLabel = document.createElement('span');
  tocLabel.textContent = englishPage ? 'Sections' : '목차';
  const tocList = document.createElement('ol');
  caseSections.forEach((section, index) => {
    const heading = section.querySelector('h2');
    if (!heading) return;
    if (!section.id) section.id = `section-${index + 1}`;
    const number = (section.querySelector('.case-section-label')?.textContent.match(/\d+/) || [])[0];
    const link = document.createElement('a');
    link.href = `#${section.id}`;
    if (number) {
      const badge = document.createElement('b');
      badge.textContent = number;
      link.append(badge);
    }
    link.append(` ${heading.textContent.trim()}`);
    const item = document.createElement('li');
    item.append(link);
    tocList.append(item);
  });
  if (tocList.children.length >= 3) {
    toc.append(tocLabel, tocList);
    caseSections[0].before(toc);
  }
}

// Every page: a button back to the top once the reader has scrolled away.
const toTop = document.createElement('button');
toTop.type = 'button';
toTop.className = 'to-top';
toTop.setAttribute('aria-label', englishPage ? 'Back to top' : '맨 위로');
toTop.textContent = '↑';
toTop.addEventListener('click', () => {
  const calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  window.scrollTo({ top: 0, behavior: calm ? 'auto' : 'smooth' });
});
document.body.append(toTop);
const syncToTop = () => toTop.classList.toggle('is-visible', window.scrollY > window.innerHeight * 1.2);
window.addEventListener('scroll', syncToTop, { passive: true });
syncToTop();

// Images without fixed heights can grow after a jump to #section and push the
// section down. Realign when the page height changes until the reader scrolls.
const keepHashTarget = (onLoad = false) => {
  let id = '';
  try { id = decodeURIComponent(window.location.hash.slice(1)); } catch { return; }
  const target = id && document.getElementById(id);
  if (!target || !('ResizeObserver' in window)) return;
  let active = true;
  // An in-page link keeps its smooth scroll; a fresh load is aligned at once.
  let initial = !onLoad;
  const observer = new ResizeObserver(() => {
    if (initial) { initial = false; return; }
    if (active) target.scrollIntoView({ block: 'start', behavior: 'instant' });
  });
  const stop = () => { active = false; observer.disconnect(); };
  ['wheel', 'touchstart', 'keydown', 'pointerdown'].forEach((type) => {
    window.addEventListener(type, stop, { once: true, passive: true });
  });
  observer.observe(document.body);
  window.setTimeout(stop, 5000);
};
window.addEventListener('hashchange', () => keepHashTarget());
if (window.location.hash) keepHashTarget(true);

document.querySelectorAll('[data-language-link]').forEach((link) => {
  link.addEventListener('click', () => {
    const destination = new URL(link.href);
    destination.hash = window.location.hash;
    link.href = destination.href;
  });
});

document.querySelectorAll('[data-filter]').forEach((button) => {
  button.addEventListener('click', () => {
    const filter = button.dataset.filter;
    document.querySelectorAll('[data-filter]').forEach((item) => {
      const active = item === button;
      item.classList.toggle('is-active', active);
      item.setAttribute('aria-pressed', String(active));
    });
    document.querySelectorAll('[data-category]').forEach((card) => {
      card.classList.toggle('is-hidden', filter !== 'all' && card.dataset.category !== filter);
    });
  });
});

const revealItems = document.querySelectorAll('.reveal');
const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
if ('IntersectionObserver' in window && !reduceMotion) {
  const observer = new IntersectionObserver((entries) => {
    entries.forEach((entry) => {
      if (entry.isIntersecting) {
        entry.target.classList.add('is-visible');
        observer.unobserve(entry.target);
      }
    });
  }, { threshold: 0.08 });
  revealItems.forEach((item) => observer.observe(item));
} else {
  revealItems.forEach((item) => item.classList.add('is-visible'));
}

const syncGroups = new Map();
document.querySelectorAll('[data-sync-group]').forEach((video) => {
  const group = video.dataset.syncGroup;
  syncGroups.set(group, [...(syncGroups.get(group) || []), video]);
});

syncGroups.forEach((videos) => {
  const master = videos[0];
  const peers = videos.slice(1);
  let syncing = false;
  let sharedDuration = Infinity;
  let groupStarted = false;

  const runTogether = (action) => {
    if (syncing) return;
    syncing = true;
    videos.forEach(action);
    syncing = false;
  };

  const updateSharedDuration = () => {
    const durations = videos.map((video) => video.duration).filter(Number.isFinite);
    if (durations.length === videos.length) sharedDuration = Math.min(...durations);
  };

  const playGroup = (time = master.currentTime || 0) => {
    runTogether((video) => {
      if (Math.abs(video.currentTime - time) > 0.08) video.currentTime = time;
      video.muted = true;
      video.defaultMuted = true;
      video.play().catch(() => {});
    });
  };

  const tryAutoplayGroup = () => {
    const wantsAutoplay = videos.some((video) => video.hasAttribute('autoplay'));
    if (reduceMotion || !wantsAutoplay || groupStarted || videos.some((video) => video.readyState < 2)) return;
    groupStarted = true;
    playGroup(0);
  };

  videos.forEach((video) => {
    video.removeAttribute('loop');
    video.addEventListener('loadedmetadata', () => {
      updateSharedDuration();
      tryAutoplayGroup();
    });
    video.addEventListener('loadeddata', tryAutoplayGroup);
    video.addEventListener('canplay', tryAutoplayGroup);
    video.addEventListener('play', () => {
      if (!syncing) playGroup(video.currentTime);
    });
    video.addEventListener('pause', () => {
      if (!syncing) runTogether((item) => item.pause());
    });
    video.addEventListener('seeking', () => runTogether((item) => {
      if (item !== video) item.currentTime = video.currentTime;
    }));
  });

  master.addEventListener('timeupdate', () => {
    if (Number.isFinite(sharedDuration) && master.currentTime >= sharedDuration - 0.08) {
      playGroup(0);
      return;
    }
    peers.forEach((peer) => {
      if (Math.abs(peer.currentTime - master.currentTime) > 0.08) peer.currentTime = master.currentTime;
    });
  });

  tryAutoplayGroup();
});

// Clips marked data-autoplay are not downloaded until they come near the viewport.
const autoplayVideos = [...document.querySelectorAll('video[data-autoplay], video[autoplay]')];
const canObserveVideos = 'IntersectionObserver' in window;
const nearbyVideos = new WeakSet();
const playMuted = (video) => {
  if (reduceMotion || (canObserveVideos && !nearbyVideos.has(video))) return;
  video.muted = true;
  video.defaultMuted = true;
  video.play().catch(() => {});
};

autoplayVideos.forEach((video) => {
  const start = Number(video.dataset.start || 0);
  if (start > 0) {
    video.addEventListener('loadedmetadata', () => {
      video.currentTime = Math.min(start, Math.max(0, video.duration - 0.05));
      playMuted(video);
    }, { once: true });
    video.addEventListener('timeupdate', () => {
      if (video.currentTime < start - 0.25) video.currentTime = Math.min(start, Math.max(0, video.duration - 0.05));
    });
  }
  if (video.readyState >= 2) playMuted(video);
  video.addEventListener('loadeddata', () => playMuted(video), { once: true });
  video.addEventListener('canplay', () => playMuted(video), { once: true });
});

if (canObserveVideos) {
  const videoObserver = new IntersectionObserver((entries) => {
    entries.forEach((entry) => {
      const video = entry.target;
      if (entry.isIntersecting) {
        nearbyVideos.add(video);
        playMuted(video);
      } else {
        nearbyVideos.delete(video);
        video.pause();
      }
    });
  }, { rootMargin: '200px 0px' });
  autoplayVideos.forEach((video) => videoObserver.observe(video));
}
