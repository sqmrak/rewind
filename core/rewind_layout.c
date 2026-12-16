#include "rewind_layout.h"
#include <math.h>

rewind_playlist_header_geometry_t RewindPlaylistHeaderGeometry(
    double header_height, double content_offset, double scrim_height) {
    double stretch = content_offset < 0.0 ? -content_offset : 0.0;
    /* the scrim follows the artwork's stretched top during a downward pull */
    rewind_playlist_header_geometry_t geometry = {
        -stretch, header_height + stretch, -stretch, scrim_height + stretch
    };
    return geometry;
}

double rewind_player_controls_width(double small, double previous, double play, double gap) {
    return small * 2 + previous * 2 + play + gap * 4;
}

int rewind_player_controls(double width, double small, double previous, double play,
                           double gap, double positions[5]) {
    double sizes[5], available, x;
    int index;
    if (!positions) return 0;
    for (index = 0; index < 5; ++index) positions[index] = 0;
    if (!isfinite(width) || !isfinite(small) || !isfinite(previous) ||
        !isfinite(play) || !isfinite(gap) || small <= 0 || previous <= 0 ||
        play <= 0 || gap < 0) return 0;
    available = width - rewind_player_controls_width(small, previous, play, gap);
    if (available < -0.001) return 0;
    gap += fmax(0, available) / 4;
    sizes[0] = sizes[4] = small;
    sizes[1] = sizes[3] = previous;
    sizes[2] = play;
    x = 0;
    for (index = 0; index < 5; ++index) {
        positions[index] = x;
        x += sizes[index] + gap;
    }
    return 1;
}

rewind_player_horizontal_t rewind_player_horizontal(double width, double left, double right, double max_width) {
    rewind_player_horizontal_t result = {0, 0};
    if (!isfinite(width) || !isfinite(left) || !isfinite(right) || !isfinite(max_width) ||
        width <= 0 || left < 0 || right < 0 || max_width <= 0 || left + right >= width) return result;
    result.width = fmin(width - left - right, max_width);
    result.x = left + (width - left - right - result.width) * 0.5;
    return result;
}

rewind_lyrics_viewport_t rewind_lyrics_viewport(double height, double content_top, double actions_height,
                                                double bottom, double margin, double gap) {
    rewind_lyrics_viewport_t result = {0, 0};
    if (!isfinite(height) || !isfinite(content_top) || !isfinite(actions_height) ||
        !isfinite(bottom) || !isfinite(margin) || !isfinite(gap) || height <= 0 || content_top < 0 ||
        actions_height < 0 || bottom < 0 || margin < 0 || gap < 0) return result;
    result.actions_y = fmax(0, height - bottom - margin - actions_height);
    result.scroll_height = fmax(0, result.actions_y - gap - content_top);
    return result;
}
