#ifndef REWIND_LAYOUT_H
#define REWIND_LAYOUT_H

typedef struct {
    double artwork_y;
    double artwork_height;
    double scrim_y;
    double scrim_height;
} rewind_playlist_header_geometry_t;

rewind_playlist_header_geometry_t RewindPlaylistHeaderGeometry(
    double header_height, double content_offset, double scrim_height);

/* widths include the play circle, so every neighbouring pair gets the same gap */
double rewind_player_controls_width(double small, double previous, double play, double gap);
int rewind_player_controls(double width, double small, double previous, double play,
                           double gap, double positions[5]);

typedef struct {
    double x;
    double width;
} rewind_player_horizontal_t;

typedef struct {
    double actions_y;
    double scroll_height;
} rewind_lyrics_viewport_t;

rewind_player_horizontal_t rewind_player_horizontal(double width, double left, double right, double max_width);
rewind_lyrics_viewport_t rewind_lyrics_viewport(double height, double content_top, double actions_height,
                                                double bottom, double margin, double gap);

#endif
