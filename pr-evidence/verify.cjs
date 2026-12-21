// Run with "node verify.cjs" after building the four fixture variants.
const { chromium } = require('playwright');
const fs = require('node:fs');
const assert = require('node:assert/strict');
const path = require('node:path');
const origin = 'https://docs.example.org';
async function pageFor(browser, dir, base, route, size) {
  const page = await browser.newPage({viewport: size});
  await page.route('**/*', async request => {
    const url = new URL(request.request().url());
    if (url.hostname === 'cdnjs.cloudflare.com' && url.pathname.endsWith('/xlsx.full.min.js'))
      return request.fulfill({path:require.resolve('xlsx/dist/xlsx.full.min.js')});
    const file = path.join(dir, url.pathname.slice(base.length), url.pathname.endsWith('/') ? 'index.html' : '');
    if(url.origin !== origin || !url.pathname.startsWith(base) || !fs.existsSync(file))
      return request.fulfill({status:404,body:'Not found'});
    await request.fulfill({path:file});
  });
  page.setDefaultTimeout(4000);
  return page;
}
async function permissions(browser, state, base){
  const dir = (base==='/'?'root-':'') + state;
  const page = await pageFor(browser,dir,base,'reference/permissions/',{width:980,height:430});
  const response = page.waitForResponse(r=>r.url().endsWith('/excel/keys.csv'));
  await page.goto(origin + base + 'reference/permissions/');
  const result = await response;
  await result.finished();
  const tables = page.locator('#tablesContainer table');
  const failed = state==='before' && base!=='/';
  if(!failed) await tables.first().waitFor();
  const count=await tables.count();
  console.log('Permission Keys',state,base,new URL(result.url()).pathname,result.status(),count,'tables');
  assert.equal(result.status(),failed?404:200);
  assert.equal(count>0,!failed);
  if(!failed) assert.match(await tables.first().innerText(),/Share Design/);
  if(base!=='/') await page.screenshot({path:'keys-'+state+'.png'});
  await page.close();
}
async function matrix(browser,state,route) {
  const base='/pr/42/';
  const page=await pageFor(browser,state,base,route,{width:1090,height:660});
  await page.goto(origin+base+route);
  const history=route.startsWith('project');
  const index=history?1:0;
  for (const channel of ['edge','stable']) {
    const row=page.locator('#test-table tr.test-details.'+channel).nth(index);
    const filter=page.locator('#checkbox_'+channel);
    await row.locator('td').first().click();
    const target=await row.evaluate(r=>getComputedStyle(r.nextElementSibling).display !== 'none');
    const details=page.locator('#test-table tr.hidden-details:visible');
    const info=(await details.innerText()).split('\n').filter(x=>x.includes('minikube')).join().trim();
    if(history && channel==='edge') await page.screenshot({path:'matrix-'+state+'.png'});
    await filter.uncheck();
    const orphaned=await details.count();
    await filter.check();
    assert.equal(await details.count(),1);
    await row.locator('td').first().click();
    assert.equal(await details.count(),0);
    console.log(history?'history':'shortcode',state,channel,JSON.stringify({correctRow:target,info,orphaned}));
    assert.equal(target,!history||state==='after');
    assert.equal(orphaned,state==='before'?1:0);
  }
  await page.close();
}
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME || '/usr/bin/chromium',args:['--no-sandbox']});
 try{
  for(const state of ['before','after']){
    await permissions(browser,state,'/');
    await permissions(browser,state,'/pr/42/');
    await matrix(browser,state,'project/compatibility-matrix/meshery-istio-past-results/');
    await matrix(browser,state,'integration/');
  }
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1})
