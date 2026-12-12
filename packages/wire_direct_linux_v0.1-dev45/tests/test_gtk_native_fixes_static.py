"""Source guards for the two independently reproduced native defects.
Actual display evidence is collected by qualify-gtk-native.sh."""
from pathlib import Path
source = Path("src/wire_gtk4_renderer.c").read_text()
init = source[source.index("WireRenderer *wire_gtk4_renderer_new"):source.index("#else")]
assert "G_APPLICATION_NON_UNIQUE" in init
assert 'g_signal_connect(s->app,"activate",G_CALLBACK(activate_r),s)' in init
assert "g_application_get_is_remote" in init
assert "GTK_POLICY_AUTOMATIC,GTK_POLICY_EXTERNAL" in source
assert "gtk_scrolled_window_set_propagate_natural_height" in source
assert "gtk_scrolled_window_set_min_content_height" in source
assert "gtk_scrolled_window_get_vadjustment" in source
assert "gtk_adjustment_set_value(local,gtk_adjustment_get_lower(local))" in source
print("PASS native lifecycle/viewport source guards (actual GTK qualification is separate)")
