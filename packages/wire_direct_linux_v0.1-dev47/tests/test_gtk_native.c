/* Display-backed test of the actual declarative MailReader host. Test-only
 * native introspection drives GTK signals; production host stays GTK-free. */
#include "wire_gtk_test_widgets.h"
#define main wire_mailreader_demo_main
#include "../examples/wire_mailreader_demo.c"
#undef main
typedef struct {
 App app;
 Rows *messages;
 GtkWindow *window;
 const char *hold_file;
 unsigned attempts;
 unsigned phase;
 int passed;
} Regression;
static size_t row_count(GtkWidget *list) {
 size_t n=0;
 for(GtkWidget *w=gtk_widget_get_first_child(list);w;w=gtk_widget_get_next_sibling(w))n++;
 return n;
}
static gboolean finish(Regression *t,int passed,const char *message){
 t->passed=passed;
 fprintf(passed?stdout:stderr,"%s %s\n",passed?"PASS":"FAIL",message);
 fflush(stdout);
 gtk_window_destroy(t->window);
 return G_SOURCE_REMOVE;
}
static GtkWidget *list_for_bar(GtkScrollbar *bar){
 GtkWidget *container=gtk_widget_get_parent(GTK_WIDGET(bar));
 return container?wire_find_widget(container,GTK_TYPE_LIST_BOX):NULL;
}
static gboolean verify_display(gpointer data){
 Regression *t=data;
 if(++t->attempts>600)return finish(t,0,"timeout waiting for native viewport or concurrent peer");
 if(t->phase==2){
  if(g_file_test(t->hold_file,G_FILE_TEST_EXISTS))return finish(t,1,"first concurrent host survived");
  return G_SOURCE_CONTINUE;
 }
 GtkWidget *window=GTK_WIDGET(t->window);
 if(!gtk_widget_get_mapped(window)||gtk_widget_get_height(window)==0)return G_SOURCE_CONTINUE;
 GtkScrollbar *bar=wire_find_backing_bar(window,200000.0);
 if(!bar)return finish(t,0,"backing adjustment missing");
 GtkAdjustment *a=gtk_scrollbar_get_adjustment(bar);
 GtkWidget *list=list_for_bar(bar);
 if(!list||row_count(list)!=100||gtk_adjustment_get_page_size(a)!=100.0)
  return finish(t,0,"resident window not exactly 100 rows");
 int min=0,natural=0;
 gtk_widget_measure(window,GTK_ORIENTATION_VERTICAL,-1,&min,&natural,NULL,NULL);
 int height=gtk_widget_get_height(window);
 if(min>760||height>900)return finish(t,0,"resident rows force oversized native window");
 if(t->phase==0){
  printf("PASS normal viewport min=%d actual=%d resident=%zu backing=%.0f\n",min,height,row_count(list),gtk_adjustment_get_upper(a));
  GtkWidget *scrolled=gtk_widget_get_ancestor(list,GTK_TYPE_SCROLLED_WINDOW);
  if(!scrolled)return finish(t,0,"private scroll viewport missing");
  gtk_adjustment_set_value(a,105.0);
  GtkListBoxRow *row=gtk_list_box_get_row_at_index(GTK_LIST_BOX(list),0);
  const char *stable=row?g_object_get_data(G_OBJECT(row),"wire-stable-id"):NULL;
  if(!stable||strcmp(stable,"message:105")||row_count(list)!=100)return finish(t,0,"range continuation failed");
  gtk_adjustment_set_value(a,199900.0);
  t->phase=1;
  return G_SOURCE_CONTINUE;
 }
 GtkWidget *scrolled=gtk_widget_get_ancestor(list,GTK_TYPE_SCROLLED_WINDOW);
 if(!scrolled)return finish(t,0,"private scroll viewport missing");
 GtkAdjustment *local=gtk_scrolled_window_get_vadjustment(GTK_SCROLLED_WINDOW(scrolled));
 if(gtk_adjustment_get_upper(local)<=gtk_adjustment_get_page_size(local))return G_SOURCE_CONTINUE;
 GListModel *controllers=gtk_widget_observe_controllers(list);
 GtkEventController *wheel=NULL;
 for(guint i=0;i<g_list_model_get_n_items(controllers);i++){
  GObject *item=g_list_model_get_item(controllers,i);
  if(GTK_IS_EVENT_CONTROLLER_SCROLL(item)){wheel=GTK_EVENT_CONTROLLER(item);break;}
  g_object_unref(item);
 }
 g_object_unref(controllers);
 if(!wheel)return finish(t,0,"native scroll controller missing");
 gboolean handled=FALSE;
 for(int i=0;i<100;i++)g_signal_emit_by_name(wheel,"scroll",0.0,1.0,&handled);
 g_object_unref(wheel);
 double local_end=gtk_adjustment_get_upper(local)-gtk_adjustment_get_page_size(local);
 if(!handled||gtk_adjustment_get_value(a)!=199900.0||gtk_adjustment_get_value(local)<local_end-1)
  return finish(t,0,"final resident rows not reachable in clipped viewport");
 GtkListBoxRow *last=gtk_list_box_get_row_at_index(GTK_LIST_BOX(list),99);
 if(!last)return finish(t,0,"final row missing");
 const char *stable=g_object_get_data(G_OBJECT(last),"wire-stable-id");
 if(!stable||strcmp(stable,"message:199999"))return finish(t,0,"final stable identity incorrect");
 g_signal_emit_by_name(list,"row-activated",last);
 GtkWidget *document=wire_find_widget(window,GTK_TYPE_TEXT_VIEW);
 if(!document)return finish(t,0,"detail projection missing");
 GtkTextBuffer *buffer=gtk_text_view_get_buffer(GTK_TEXT_VIEW(document));
 GtkTextIter from,to; gtk_text_buffer_get_bounds(buffer,&from,&to);
 char *body=gtk_text_buffer_get_text(buffer,&from,&to,FALSE);
 gboolean ok=strstr(body,"Stable Wire identity: message:199999")!=NULL;
 g_free(body);
 if(!ok)return finish(t,0,"semantic selection did not update document");
 printf("PASS final backing range=199900 resident=100 selected=message:199999 clipped scrollbar=%.0f/%.0f\n",gtk_adjustment_get_value(local),local_end);
 fflush(stdout);
 /* Exercise the same live backing object becoming empty and then small.
  * Only the host makes the range request; the renderer must reset its bar. */
 t->messages->count=0;
 if(t->app.renderer->v->show_list_range(t->app.renderer,t->app.messages,199900,100)!=WIRE_OK||
    row_count(list)!=0||gtk_adjustment_get_upper(a)!=0.0||
    gtk_adjustment_get_page_size(a)!=0.0||gtk_adjustment_get_value(a)!=0.0)
  return finish(t,0,"empty collection retained stale scrollbar or rows");
 t->messages->count=12;
 if(t->app.renderer->v->show_list_range(t->app.renderer,t->app.messages,0,100)!=WIRE_OK||
    row_count(list)!=12||gtk_adjustment_get_upper(a)!=12.0||
    gtk_adjustment_get_page_size(a)!=12.0||gtk_adjustment_get_value(a)!=0.0)
  return finish(t,0,"small collection did not restore bounded scrollbar");
 puts("PASS empty/replaced native collection resets adjustment and resident window");
 if(t->hold_file){
  t->phase=2;
  puts("READY first host remains active");fflush(stdout);
  return G_SOURCE_CONTINUE;
 }
 return finish(t,1,"native display qualification");
}
int main(int argc,char **argv){
 if(argc<2||argc>3)return 2;
 WireRenderer *r=wire_gtk4_renderer_new();
 if(!r)return 3;
 Rows folders={12,"folder",{{0}},{{0}}},messages={200000,"message",{{0}},{{0}}};
 WireListSource fs={&folders,rows_count,rows_range},ms={&messages,rows_count,rows_range};
 WireNamedListSource named[]={{"folders",&fs},{"messages",&ms}};
 Regression t={.app={r,0,0,0},.messages=&messages,.hold_file=argc==3?argv[2]:NULL};
 WireUILoadContext lc={r,named,2,loaded,&t.app,virtual_list_loaded,&t.app};
 WireHandle root=0;
 if(r->v->set_dispatch(r,event,&t.app)!=WIRE_OK||wire_ui_load_file(argv[1],&lc,&root)!=WIRE_OK||t.app.message_window!=100){r->v->destroy(r);return 4;}
 GListModel *windows=gtk_window_get_toplevels();
 if(g_list_model_get_n_items(windows)!=1){r->v->destroy(r);return 5;}
 t.window=GTK_WINDOW(g_list_model_get_item(windows,0));
 g_timeout_add(100,verify_display,&t);
 WireResult rc=r->v->run(r);
 g_object_unref(t.window);
 r->v->destroy(r);
 return rc==WIRE_OK&&t.passed?0:6;
}
