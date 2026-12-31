// The choices are kept in this browser. The layout applies them, so they are there before the first paint.
export function setUpThemeMenu(form) {
  form.elements.theme.value = localStorage.getItem('theme') || 'computer'
  form.elements.flavour.value = document.documentElement.dataset.flavour
  form.addEventListener('change', ({ target }) => {
    localStorage.setItem(target.name, target.value)
    window.applyTheme()
  })
}
