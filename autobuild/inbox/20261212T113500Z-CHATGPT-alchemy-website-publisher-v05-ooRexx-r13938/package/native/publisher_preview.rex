/* Native private preview. Never builds production and never deploys. */
signal on syntax name failed
parse arg first second third fourth fifth
if first=='--mode' then do
  mode=second;stage=third;builder=fourth;out=fifth
end
else do
  mode=first;stage=second;builder=third;out=fourth
end
if mode\='preview' | stage='' | builder='' | out='' then do
  say 'USAGE: rexx native/publisher_preview.rex preview /private/stage /site-root /private/unused-preview'
  exit 64
end
manifest=.CmsPublisherNativePreview~new~build(stage,builder,out)
say 'PREVIEW_READY' manifest['pages']~items 'PAGES NOINDEX NOT_DEPLOYED'
exit 0
failed:
 say 'PREVIEW_DENIED' condition('C') condition('D')
 exit 2
::requires 'CmsPublisherNativePreview.cls'
