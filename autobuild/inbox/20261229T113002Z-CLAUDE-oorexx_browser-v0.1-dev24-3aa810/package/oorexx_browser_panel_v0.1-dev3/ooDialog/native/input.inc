// Translate terminal key codes to Windows VKeys where there is an unambiguous
// mapping. Terminals do not expose physical left/right modifiers or lock state.
 int virtualKey(wint_t k,bool special){
  if(special){switch(k){case KEY_UP:return 38;case KEY_DOWN:return 40;case KEY_LEFT:return 37;case KEY_RIGHT:return 39;case KEY_HOME:return 36;case KEY_END:return 35;case KEY_PPAGE:return 33;case KEY_NPAGE:return 34;case KEY_DC:return 46;case KEY_BACKSPACE:return 8;case KEY_ENTER:return 13;case KEY_BTAB:return 9;default:if(k>=KEY_F(1)&&k<=KEY_F(12))return 112+k-KEY_F(1);return 0;}}
  if(k==127||k==8)return 8;
  if(k==10||k==13)return 13;
  if(k==9||k==27||k==32)return k;
  if(k>='a'&&k<='z')return k-'a'+'A';
  if((k>='A'&&k<='Z')||(k>='0'&&k<='9'))return k;
  return 0;
 }
 void keyNotes(D&d,C&c,wint_t k,bool special){
  int vk=virtualKey(k,special);if(!vk)return;
  if(c.kind=="LISTVIEW"||c.kind=="TREEVIEW"){note(d,c,"KEYDOWN",str(vk));note(d,c,"KEYDOWNEX",str(vk)+FS+"0 0 0"+FS);}
  if(c.kind=="TAB")note(d,c,"KEYDOWN",str(vk));
  if(c.kind=="LIST"&&has(c.opts,"KEYINPUT"))note(d,c,"VKEYTOITEM",str(vk)+FS+str(max(0,c.sel)));
 }
 int trackPage(C&c){return c.page<0?max(1,(int)((c.high-(N)c.low)/5)):c.page;}
 bool trackKey(D&d,C&c,wint_t k,bool special){
  if(c.kind!="TRACKBAR"||!special)return false;
  S code;N pos=c.pos;
  switch(k){case KEY_LEFT:case KEY_UP:pos-=c.line;code="UP";break;case KEY_RIGHT:case KEY_DOWN:pos+=c.line;code="DOWN";break;case KEY_PPAGE:pos-=trackPage(c);code="PAGEUP";break;case KEY_NPAGE:pos+=trackPage(c);code="PAGEDOWN";break;case KEY_HOME:pos=c.low;code="TOP";break;case KEY_END:pos=c.high;code="BOTTOM";break;default:return false;}
  c.pos=bound(pos,c.low,c.high);note(d,c,"TRACK",str(c.pos)+FS+code);
  // No key-up events in normal terminal protocols; close each key gesture here.
  note(d,c,"TRACK",str(c.pos)+FS+"ENDTRACK");return true;
 }
