# Full-window and fullscreen controls

The footer was removed. The canvas and its container fill the viewport with no reserved strip at 1152 x 720, 800 x 900 and 1280 x 720. Real short and held clicks were delivered during the 125-second regression. The engine continued rendering after resizing and reload.

The generated MAP01 fullscreen card loaded, its dismiss button worked and it did not repeat after reloading in the same browser session. The persistent Full screen button remained visible.

The button and Shift+F11 enter/exit event paths passed with a test fullscreen adapter. The engine gamma value remained 1 before and after shortcut use. Both offscreen WebView and owned muted headless Chrome denied native requestFullscreen with TypeError: not granted. A separate plain HTML button in the same Chrome host also failed despite userActivation=true. Native OS fullscreen was therefore not verified. No visible browser window was opened.

After the controls run, the revised On Air tally was held and captured at 1152 x 720 and 800 x 600. Both screenshots show all labels and values fully inset, readable pixel lettering and a single Time 0:13 row. Screenshots: tally-1152x720.png and tally-800x600.png.

The isolated next-scope prompt implementation is in prompts/index.html, prompts/script.js and prompts/settings.js. It has passed syntax checks but has not been integrated or browser-tested.
