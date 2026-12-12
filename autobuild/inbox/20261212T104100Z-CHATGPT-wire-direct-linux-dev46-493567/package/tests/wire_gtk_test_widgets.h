/* Test-only native inspection. Never installed or exposed by Wire ABI. */
#ifndef WIRE_GTK_TEST_WIDGETS_H
#define WIRE_GTK_TEST_WIDGETS_H
#include <gtk/gtk.h>
static inline GtkWidget *wire_find_widget(GtkWidget *w,GType type) {
    if (G_TYPE_CHECK_INSTANCE_TYPE(w,type)) return w;
    for(GtkWidget *child=gtk_widget_get_first_child(w);child;child=gtk_widget_get_next_sibling(child)){
        GtkWidget *found=wire_find_widget(child,type);
        if(found)return found;
    }
    return NULL;
}
static inline GtkScrollbar *wire_find_backing_bar(GtkWidget *w,double upper) {
    if(GTK_IS_SCROLLBAR(w)&&gtk_adjustment_get_upper(gtk_scrollbar_get_adjustment(GTK_SCROLLBAR(w)))==upper)
        return GTK_SCROLLBAR(w);
    for(GtkWidget *child=gtk_widget_get_first_child(w);child;child=gtk_widget_get_next_sibling(child)){
        GtkScrollbar *found=wire_find_backing_bar(child,upper);
        if(found)return found;
    }
    return NULL;
}
#endif
