/* Rasen Falcon-compatible PRIVATE preview of an already native-staged candidate.
 * Rendering is native ooRexx; all external presentation assets are read from
 * the separately owned Rasen Falcon site source (no vendored site builder).
 * This class implements ONLY PREVIEW, not production release, Wire or HTTPS.
 */
::class CmsPublisherNativePreview public

::method build
  use strict arg stage, siteRoot, target
  if \SysFileExists(stage'/staging.json') then raise syntax 93.900 additional('STAGING_RECEIPT_MISSING')
  if SysFileExists(target) then raise syntax 93.900 additional('PREVIEW_OUTPUT_EXISTS')
  if target~left(1)\='/' | pos('/../',target)>0 then -
    raise syntax 93.900 additional('PRIVATE_ABSOLUTE_OUTPUT_REQUIRED')
  report=.json~fromJSON(self~read(stage'/staging.json'))
  if report['schema']\='rasenfalcon.publisher-stage/0.1' | -
      report['state']\='CANDIDATE_UNREVIEWED' | report['authority']\='NONE' | -
      report['site']\='rasenfalcon.com' then raise syntax 93.900 additional('STAGE_NOT_CANDIDATE')
  if report['native_revision_verified']\=0 | report['production_build_allowed']\=0 then -
    raise syntax 93.900 additional('FORGED_NATIVE_OR_BUILD_AUTHORITY')
  if \report['pages']~isA(.Array) | report['pages']~items\=9 then -
    raise syntax 93.900 additional('STAGING_PAGE_COUNT')
  if report['cms_release_receipts']~items\=0 | report['wire_release_receipts']~items\=0 then -
    raise syntax 93.900 additional('FORGED_RELEASE_RECEIPTS')
  config=.json~fromJSON(self~read(stage'/content/site.json'))
  if config['schema']\='rasenfalcon.site/0.1' | config['domain']\='rasenfalcon.com' then -
    raise syntax 93.900 additional('WRONG_SITE_CONFIGURATION')
  if report['site_config_sha256']\=.SHA256~new(.json~toJSON(config))~digest then -
    raise syntax 93.900 additional('STAGE_SITE_CONFIG_HASH_MISMATCH')
  pages=.directory~new
  do entry over report['pages']
    slug=entry['slug']
    if slug==.nil | pages~hasIndex(slug) then raise syntax 93.900 additional('DUPLICATE_STAGE_PAGE')
    file=stage'/content/pages/'slug'.json'
    if \SysFileExists(file) then raise syntax 93.900 additional('STAGE_PAGE_MISSING:'slug)
    page=.json~fromJSON(self~read(file))
    if page['slug']\=slug | page['status']\='candidate' then -
      raise syntax 93.900 additional('UNTRUSTED_STAGE_PAGE:'slug)
    if .SHA256~new(.json~toJSON(page))~digest\=entry['content_sha256'] then -
      raise syntax 93.900 additional('STAGE_PAGE_HASH_MISMATCH:'slug)
    pages[slug]=page
  end
  if pages~items\=9 then raise syntax 93.900 additional('PAGE_IDENTITY_COUNT')
  -- Validate *all* inputs before creating the output directory.
  generated=.directory~new
  do slug over pages~allIndexes~sort
    generated[slug]=self~render(config,pages,slug)
  end
  do name over .array~of('site.css','site.js','favicon.svg')
    if \SysFileExists(siteRoot'/assets/'name) then -
      raise syntax 93.900 additional('EXTERNAL_SITE_ASSET_MISSING:'name)
  end
  if SysMkDir(target)\=0 then raise syntax 93.900 additional('PREVIEW_CREATE_FAILED')
  if SysMkDir(target'/assets')\=0 then raise syntax 93.900 additional('PREVIEW_ASSETS_FAILED')
  do name over .array~of('site.css','site.js','favicon.svg')
    self~write(target'/assets/'name,self~read(siteRoot'/assets/'name))
  end
  manifestPages=.array~new
  do slug over pages~allIndexes~sort
    html=generated[slug]
    if slug=='home' then path=target'/index.html'
    else do
      if SysMkDir(target'/'slug)\=0 then raise syntax 93.900 additional('PAGE_DIR_FAILED')
      path=target'/'slug'/index.html'
    end
    self~write(path,html)
    info=.directory~new
    info['slug']=slug
    if slug=='home' then info['file']='index.html'
    else info['file']=slug'/index.html'
    if slug=='home' then info['path']='/'
    else info['path']='/'slug'/'
    info['sha256']=.SHA256~new(html)~digest
    info['content_sha256']=.SHA256~new(.json~toJSON(pages[slug]))~digest
    info['status']='candidate'
    manifestPages~append(info)
  end
  self~write(target'/robots.txt','User-agent: *' || '0a'x || 'Disallow: /' || '0a'x)
  manifest=.directory~new
  manifest['schema']='rasenfalcon.build/0.1'
  manifest['mode']='preview'
  manifest['site_digest']=.SHA256~new(.json~toJSON(config))~digest
  manifest['pages']=manifestPages
  manifest['source']='native ooRexx publisher stage content/pages/*.json'
  manifest['wire_builder_target']='WIRE-UI-DESIGN/0.7'
  manifest['runtime_target']='WIRE-UI/0.1'
  manifest['not_a_wire_release']=.json~true
  manifest['publication_authority']='NONE'
  manifest['deployment']='NOT_PERFORMED'
  -- Last file records a complete local preview; never a deployed service.
  self~write(target'/build-manifest.json',.json~toJSON(manifest) || '0a'x)
  return manifest

::method render private
  use strict arg config,pages,slug
  page=pages[slug]
  assets='assets/'
  home='index.html'
  if slug\='home' then do;assets='../assets/';home='../index.html';end
  content='<!doctype html>' || '0a'x || -
    '<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">' || -
    '<meta name="robots" content="noindex,nofollow"><meta name="color-scheme" content="light">' || -
    '<meta name="theme-color" content="#f5f1e6"><meta name="description" content="' || self~escape(page['summary']) || '">' || -
    '<link rel="stylesheet" href="'assets'site.css"><link rel="icon" type="image/svg+xml" href="'assets'favicon.svg">' || -
    '<title>'self~escape(page['title'])' — Rasen Falcon</title></head>' || '0a'x || -
    '<body><a class="skip-link" href="#main">Skip to content</a><div class="site-shell">' || -
    '<header class="masthead"><a class="identity" href="'home'">RASEN · FALCON</a><button id="menu-button" class="menu-toggle" aria-expanded="false" aria-controls="primary-navigation">Menu</button><nav id="primary-navigation" aria-label="Primary navigation"><a href="'home'">Home</a>'
  do navSlug over config['navigation']
    if slug=='home' then dest=navSlug'/index.html'
    else dest='../'navSlug'/index.html'
    content||='<a href="'dest'">'self~escape(pages[navSlug]['nav_label'])'</a>'
  end
  content||='</nav></header><main id="main"><section class="hero hero-home"><div class="hero-copy">' || -
    '<p class="eyebrow">'self~escape(page['eyebrow'])'</p><h1>'self~escape(page['headline'])'</h1>' || -
    '<p class="hero-intro">'self~escape(page['intro'])'</p>' || -
    '<div class="hero-actions"><span class="edition">FIELD NOTES / 'self~escape(config['edition'])'</span></div>' || -
    '</div><div class="hero-art"><div class="seal-back"><span class="seal-number">R / F</span>' || -
    '<span class="seal-caption">EXPERIMENTAL SYSTEMS</span></div></div></section>' || -
    '<div class="page-body"><div class="editorial-intro"><span class="display-label">01 / THE SUBJECT</span>' || -
    '<p>'self~escape(page['summary'])'</p></div>'
  sections=page['sections'];total=sections~items
  do i=1 to total
    item=sections[i]
    content||='<section class="editorial-section"><div class="section-number">'right(i,2,'0')' / 'right(total,2,'0')'</div>' || -
      '<div class="section-content"><h2>'self~escape(item['heading'])'</h2><p>'self~escape(item['body'])'</p>'
    if item~hasIndex('points') then do
      content||='<ul class="point-list">'
      do pt over item['points']
        content||='<li>'self~escape(pt)'</li>'
      end
      content||='</ul>'
    end
    content||='</div></section>'
  end
  content||='</div><section class="related"><div class="related-heading"><h2>Explore the work.</h2></div><div class="related-grid">'
  if page~hasIndex('related') then do link over page['related']
    if slug=='home' then dest=link'/index.html'
    else dest='../'link'/index.html'
    if link=='home' then dest=home
    content||='<a class="related-card" href="'dest'"><span class="card-title">' || -
      self~escape(pages[link]['title'])'</span><span class="card-text">'self~escape(pages[link]['summary'])'</span></a>'
  end
  content||='</div></section><section class="outro"><h2>There is more to make.</h2></section></main>' || -
    '<footer class="footer"><div class="footer-top"><p class="footer-name">RASEN FALCON</p></div>' || -
    '<div class="footer-baseline"><span>Private candidate — not published.</span><span>'self~escape(config['footer'])'</span></div>' || -
    '</footer></div><script src="'assets'site.js" defer></script></body></html>' || '0a'x
  return content

::method escape private
  use strict arg value
  s=value~string
  s=changestr('&','&amp;',s)
  s=changestr('<','&lt;',s)
  s=changestr('>','&gt;',s)
  s=changestr('"','&quot;',s)
  s=changestr("'",'&#39;',s)
  return s

::method read private
  use strict arg file
  call stream file,'C','OPEN READ'
  bytes=charin(file,1,chars(file))
  call stream file,'C','CLOSE'
  return bytes

::method write private
  use strict arg file,bytes
  if SysFileExists(file) then raise syntax 93.900 additional('NO_OVERWRITE:'file)
  call stream file,'C','OPEN WRITE'
  left=charout(file,bytes,1)
  call stream file,'C','CLOSE'
  if left\=0 then raise syntax 93.900 additional('SHORT_PREVIEW_WRITE')
  return 1

::requires 'json.cls'
::requires 'crypto.cls'
