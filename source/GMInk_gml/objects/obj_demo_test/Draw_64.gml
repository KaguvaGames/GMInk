var _more = bench == undefined ? 0 : bench.good, _less = bench == undefined ? 0 : bench.bad;
draw_clear(#101820);
draw_set_font(-1);
draw_set_colour(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_text_transformed(20, 20, $"Self-test: {stage_name}\n{passed + _more} passed, {failed + _less} failed" + (ended ? "\nfinished" : ""), 2, 2, 0);
