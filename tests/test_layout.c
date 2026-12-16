#include "rewind_layout.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

int main(void) {
    const double rows[] = {278, 286, 336, 502, 720};
    double x[5], sizes[] = {42, 45, 63, 45, 42};
    unsigned row;
    int index;
    const double offsets[] = {-240, -30, 0, 120};
    for (row = 0; row < sizeof(offsets) / sizeof(offsets[0]); ++row) {
        rewind_playlist_header_geometry_t g = RewindPlaylistHeaderGeometry(300, offsets[row], 80);
        double stretch = fmax(0, -offsets[row]);
        assert(g.artwork_y == -stretch && g.scrim_y == g.artwork_y);
        assert(g.artwork_height == 300 + stretch);
        assert(g.scrim_height == 80 + stretch);
        assert(g.scrim_y + g.scrim_height == 80);
    }
    for (row = 0; row < sizeof(rows) / sizeof(rows[0]); ++row) {
        assert(rewind_player_controls(rows[row], 42, 45, 63, 8, x));
        assert(x[0] == 0);
        assert(fabs(x[4] + sizes[4] - rows[row]) < 0.001);
        for (index = 1; index < 5; ++index)
            assert(x[index] - x[index - 1] - sizes[index - 1] >= 7.999);
        assert(fabs(x[2] + sizes[2] / 2 - rows[row] / 2) < 0.001);
    }
    assert(rewind_player_controls(269, 42, 45, 63, 8, x));
    assert(!rewind_player_controls(268, 42, 45, 63, 8, x));
    assert(!rewind_player_controls(NAN, 42, 45, 63, 8, x));
    assert(!rewind_player_controls(300, -1, 45, 63, 8, x));
    assert(!rewind_player_controls(300, 42, 45, 63, 8, NULL));
    {
        const struct { double width, left, right, cap, expected_x, expected_width; } cases[] = {
            {320, 0, 0, 620, 0, 320},
            {844, 47, 47, 1200, 47, 750},
            {852, 59, 0, 1200, 59, 793},
            {1024, 0, 0, 620, 202, 620},
            {1366, 24, 24, 1200, 83, 1200}
        };
        for (row = 0; row < sizeof(cases) / sizeof(cases[0]); ++row) {
            rewind_player_horizontal_t g = rewind_player_horizontal(cases[row].width, cases[row].left,
                cases[row].right, cases[row].cap);
            assert(fabs(g.x - cases[row].expected_x) < 0.001);
            assert(fabs(g.width - cases[row].expected_width) < 0.001);
            assert(g.x >= cases[row].left && g.x + g.width <= cases[row].width - cases[row].right);
        }
        assert(rewind_player_horizontal(320, 200, 200, 620).width == 0);
        assert(rewind_player_horizontal(NAN, 0, 0, 620).width == 0);
    }
    {
        const struct { double height, top, button, bottom, margin, gap; } cases[] = {
            {278, 122, 38, 0, 16, 7},
            {250, 122, 38, 0, 16, 7},
            {844, 184, 44, 34, 18, 8},
            {390, 140, 44, 21, 18, 8},
            {90, 70, 44, 0, 18, 8}
        };
        for (row = 0; row < sizeof(cases) / sizeof(cases[0]); ++row) {
            rewind_lyrics_viewport_t g = rewind_lyrics_viewport(cases[row].height, cases[row].top,
                cases[row].button, cases[row].bottom, cases[row].margin, cases[row].gap);
            assert(g.actions_y >= 0 && g.scroll_height >= 0);
            if (g.scroll_height > 0) assert(cases[row].top + g.scroll_height + cases[row].gap <= g.actions_y + 0.001);
            assert(g.actions_y + cases[row].button + cases[row].bottom <= cases[row].height + 0.001);
        }
        assert(rewind_lyrics_viewport(NAN, 0, 44, 0, 18, 8).scroll_height == 0);
    }
    puts("all player layout checks passed");
    return 0;
}
