/* hello.c — the template app: one screen, a counter on the jog dial, BACK closes it.
 *
 * Behaviour (test.sh depends on it):
 *   turn the jog dial (or tilt up/down) -> the number changes, title "count <n>"
 *   push the jog dial or tap the button  -> the number goes back to 0, title "count 0"
 *   BACK -> g80_back_unhandled(): the launcher closes the app (nothing to go back to)
 *   on_quit -> save/hello.json {"count": n}, read again on the next start
 * Screen: 1280x627 (G80_APP_W x G80_APP_H), big type: people read it while parked, at arm's length.
 */
#include "g80app.h"
#include "g80_safety.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    int count;
    int pressed;  /* the button is under the finger */
    g80_safety safety;
} hello;

static g80_button reset_button(const hello *h)
{
    g80_button b;
    memset(&b, 0, sizeof b);
    b.x = 100;
    b.y = 400;
    b.w = 360;
    b.h = 120;
    b.label = "Reset";
    b.focused = 1;
    b.pressed = h->pressed;
    return b;
}

static void set_count(g80_app *a, hello *h, int n)
{
    char t[64];
    h->count = n;
    snprintf(t, sizeof t, "count %d", n);
    g80_set_title(a, t);  /* the line under the app's tile in the launcher */
    g80_redraw(a);
}

static void draw(g80_app *a, cairo_t *cr, void *ud)
{
    hello *h = ud;
    (void)a;
    char s[64];
    g80_fill_background(cr, G80_APP_W, G80_APP_H);
    g80_text(cr, G80_FONT_BOLD, 48, 100, 110, G80_COL_TEXT, "Hello, G80");
    g80_text_box(cr, G80_FONT_REGULAR, 32, 22, 100, 150, 1080, 110, G80_ALIGN_LEFT, G80_COL_TEXT2,
                 "Turn the jog dial to count. Push it to reset. BACK closes the app.");
    snprintf(s, sizeof s, "%d", h->count);
    g80_text(cr, G80_FONT_BOLD, 120, 100, 360, G80_COL_TEXT, s);
    g80_button b = reset_button(h);
    g80_button_draw(cr, &b, 36);
    g80_safety_draw(&h->safety, cr);
}

static void on_parked(g80_app *a, int parked, void *ud)
{
    hello *h = ud;
    (void)a;
    g80_safety_on_parked(&h->safety, parked);
}

static void on_key(g80_app *a, g80_key k, g80_keystate st, int n, void *ud)
{
    hello *h = ud;
    if (g80_safety_on_key(&h->safety, k, st, n)) return;
    if (st != G80_PRESS) return;
    switch (k) {
    case G80_KEY_BACK:
        g80_back_unhandled(a);  /* every app must answer BACK, or the launcher closes it after 150 ms */
        return;
    case G80_KEY_JOG:
        set_count(a, h, h->count + n);
        return;
    case G80_KEY_UP:
        set_count(a, h, h->count + 1);
        return;
    case G80_KEY_DOWN:
        set_count(a, h, h->count - 1);
        return;
    case G80_KEY_PUSH:
        set_count(a, h, 0);
        return;
    default:
        return;
    }
}

static void on_pointer(g80_app *a, g80_ptr kind, int x, int y, void *ud)
{
    hello *h = ud;
    if (g80_safety_on_pointer(&h->safety, kind, x, y)) return;
    g80_button b = reset_button(h);
    int was = h->pressed;
    h->pressed = kind != G80_PTR_UP && g80_button_hit(&b, x, y);
    if (was != h->pressed) g80_redraw(a);
}

static void on_tap(g80_app *a, int x, int y, void *ud)
{
    hello *h = ud;
    if (g80_safety_on_tap(&h->safety, x, y)) return;
    g80_button b = reset_button(h);
    if (g80_button_hit(&b, x, y)) set_count(a, h, 0);
}

static void on_quit(g80_app *a, void *ud)
{
    hello *h = ud;
    char path[512], buf[64];
    if (g80_save_path(a, "hello.json", path, sizeof path)) {
        int len = snprintf(buf, sizeof buf, "{\"count\": %d}\n", h->count);
        g80_write_atomic(path, buf, (size_t)len);
    }
    g80_log("hello quit: count=%d", h->count);
}

int main(int argc, char **argv)
{
    g80_app *a = g80_init(&argc, argv, "hello");  /* must equal app.json "id" (the folder name) */
    if (!a) return 1;
    hello h;
    memset(&h, 0, sizeof h);
    g80_safety_style st = g80_safety_style_dark();
    g80_safety_init(&h.safety, a, "hello", &st);
    char path[512];
    if (g80_save_path(a, "hello.json", path, sizeof path)) {
        size_t len;
        char *txt = g80_read_file(path, 4096, &len);
        if (txt) {
            g80j *j = g80j_parse(txt, len, NULL, 0);
            h.count = (int)g80j_getn(j, "count", 0);
            g80j_free(j);
            free(txt);
        }
    }
    g80_callbacks cb;
    memset(&cb, 0, sizeof cb);
    cb.on_draw = draw;
    cb.on_key = on_key;
    cb.on_pointer = on_pointer;
    cb.on_tap = on_tap;
    cb.on_quit = on_quit;
    cb.on_parked = on_parked;
    return g80_run(a, &cb, &h);
}
