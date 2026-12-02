'use strict';

const papers = [
    ['burrito', 'Burrito tax', 'beam'],
    ['payrise', 'Adviser pay rise', 'sign'],
    ['toothpicks', 'Ban toothpicks', 'sign'],
    ['horns', 'More horns', 'beam'],
    ['buspass', 'Free bus pass', 'sign'],
    ['beard', 'Beard policy', 'beam']
];
const main = document.querySelector('main');
const tray = document.getElementById('tray');
const paper = document.getElementById('paper');
const effect = document.getElementById('effect');
const count = document.getElementById('count');
const verdict = document.getElementById('verdict');
const replay = document.getElementById('replay');
const buttons = ['sign', 'beam'].map(id => document.getElementById(id));
const asset = name => 'art/desk/' + name + '.webp';
let index = 0;
let correct = 0;
let animating = false;
let ended = false;
let deadline;

function showPaper() {
    const [file, label] = papers[index];
    paper.alt = label;
    paper.src = asset(file);
    count.textContent = 'Paper ' + (index + 1) + ' / ' + papers.length;
    delete tray.dataset.choice;
    effect.hidden = true;
    animating = false;
}

function finish() {
    if (ended) return;
    ended = true;
    clearTimeout(deadline);
    const won = correct === papers.length;
    const assisted = thirdTryPass('desk', won);
    const result = won || assisted ? 'good' : 'bad';
    main.dataset.state = 'finished';
    paper.hidden = true;
    effect.hidden = true;
    verdict.hidden = false;
    for (const button of buttons) button.hidden = true;
    count.textContent = correct + ' / ' + papers.length;
    verdict.textContent = assisted ? 'Third try. Papers passed.' : won ? 'In perfect order.' : 'Papers misfiled.';
    const fields = { game: 'desk', result, correct, papers: index, assisted };
    window.vrqResult = fields;
    // Leave the verdict on screen briefly before the host dismisses its overlay.
    setTimeout(() => {
        window.parent.postMessage({ type: 'vrq-minigame', ...fields }, '*');
        if (window === window.parent) replay.hidden = false;
    }, 900);
}

function choose(choice) {
    if (main.dataset.state !== 'playing' || animating || ended) return;
    animating = true;
    if (papers[index][2] === choice) correct++;
    index++;
    tray.dataset.choice = choice;
    effect.src = asset(choice === 'beam' ? 'fold' : 'pen');
    effect.hidden = false;
    setTimeout(() => {
        if (ended) return;
        if (index === papers.length) finish();
        else showPaper();
    }, 275);
}

for (const button of buttons) button.addEventListener('click', () => choose(button.id));
tray.addEventListener('click', () => choose('sign'));
main.addEventListener('contextmenu', event => event.preventDefault());
main.addEventListener('pointerup', event => {
    if (event.button === 2 && event.isPrimary) choose('beam');
});
addEventListener('keydown', event => {
    const choice = { KeyA: 'sign', KeyD: 'beam' }[event.code];
    if (choice) {
        event.preventDefault();
        if (!event.repeat) choose(choice);
    } else if (event.repeat && ['Space', 'Enter'].includes(event.code)) {
        event.preventDefault();
    }
});
replay.addEventListener('click', () => location.reload());

async function startDesk() {
    // Decode the short deck before starting its single round clock.
    const files = [...papers.map(([name]) => name), 'sign', 'beam', 'pen', 'fold', 'table'];
    await Promise.all(files.map(name => {
        const image = new Image();
        image.src = asset(name);
        return image.decode();
    }));
    showPaper();
    main.dataset.state = 'playing';
    deadline = setTimeout(finish, 48000);
}
startDesk().catch(() => {
    // Preserve the same exit contract if the host failed to package an image.
    finish();
});
