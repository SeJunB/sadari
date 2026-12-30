const button = document.querySelector('#share');
const message = document.querySelector('output');
const link = document.querySelector('input');
const url = location.origin + location.pathname;

button.hidden = false;
button.addEventListener('click', async () => {
  message.textContent = '';
  link.hidden = true;
  if (navigator.share) {
    try {
      await navigator.share({title: document.title, url});
      return;
    } catch (error) {
      if (error.name === 'AbortError') return;
    }
  }
  try {
    await navigator.clipboard.writeText(url);
    message.textContent = '링크를 복사했어요.';
  } catch {
    message.textContent = '아래 링크를 복사해 공유하세요.';
    link.value = url;
    link.hidden = false;
    link.select();
  }
});
