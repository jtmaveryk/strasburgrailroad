// Optional browser checks for the local, standalone report. Requires Node,
// Playwright and Chrome. It only opens the generated file in a fresh context.
const assert = require("node:assert/strict")
const {pathToFileURL} = require("node:url")
const path = require("node:path")
const fs = require("node:fs")
const {chromium} = require("playwright")

async function test() {
    const file = path.resolve(process.argv[2] || "previews/rail-drive/review.html")
    const output = process.argv[3]
    const full = process.argv.includes("--all")
    const browser = await chromium.launch({channel:"chrome", headless:true})
    const errors = []
    const widths = [1376, 810, 390]
    try {
        const context = await browser.newContext({offline:true})
        const screen = await context.newPage()
        screen.setDefaultTimeout(5000)
        screen.on("pageerror",error=>errors.push(error.message))
        screen.on("request",r=>{
            if (!/^(?:data:|file:)/.test(r.url())) errors.push("external resource")
        })
        await screen.goto(pathToFileURL(file).href)
        assert.equal(await screen.locator("#engine option").count(),60)
        const tab = page=>screen.locator('[data-page="'+page+'"]').click()
        const pick = num=>screen.selectOption("#engine","stock-"+num)
        const visible = selector=>screen.locator(selector).first().isVisible()
        const extents = async name=>{
            const info = await screen.evaluate(()=>({
                w:innerWidth, actual:document.documentElement.scrollWidth,
                height:document.documentElement.scrollHeight, title:document.querySelector("h1")?.textContent,
                broken:[...document.querySelectorAll("figure img")].filter(x=>x.complete&&!x.naturalWidth).length
            }))
            if (info.actual>info.w+1 || info.broken>0 || !info.title) errors.push(name+" "+JSON.stringify(info))
            return info
        }
        const capture = async name=>{
            if (output && output!=="--all") {
                fs.mkdirSync(output,{recursive:true})
                await screen.screenshot({path:path.join(output,name+".png"),fullPage:false})
            }
        }
        const views = ["engine","loads","line","motion","roster","gallery"]
        for(const width of widths) {
            await screen.setViewportSize({width,height:width===390?862:970})
            await tab("engine")
            await pick("094")
            for(const view of views) {
                await tab(view)
                await extents(view)
                assert.equal(await screen.locator('nav [aria-current]').getAttribute("data-page"),view)
                if (view==="loads") {
                    assert.equal(await screen.locator("#cars option").count(),14)
                    await screen.selectOption("#cars","stock-028")
                    assert.equal(await screen.locator("#setTable tbody tr").count(),14)
                }
                if (view==="engine") {
                    await screen.locator('[data-mode="light"]').click()
                    assert.match(await screen.innerText("#levels"),/5\.1 s/)
                    await screen.locator('[data-mode="loaded"]').click()
                    assert.match(await screen.innerText("#levels"),/29\.1 s/)
                }
                if (view==="line") {
                    await screen.locator('[data-leg="home"]').click()
                    await screen.selectOption("#metric","7")
                    await screen.locator("#milepost").focus()
                    await screen.keyboard.press("End")
                    assert.match(await screen.innerText("#location"),/3\.\d+ mi/)
                    assert.match(await screen.innerText("main"),/45-minute consumption test/)
                    assert.match(await screen.innerText("main"),/Starting with 1% of one supply/)
                    await screen.keyboard.press("Home")
                    await screen.locator('[data-leg="outbound"]').click()
                    await screen.selectOption("#metric","3")
                    await screen.locator("#trace").hover({position:{x:Math.round((await screen.locator("#trace").boundingBox()).width*.45),y:40}})
                }
                if (view==="roster") {
                    await screen.fill("#search","")
                    await screen.selectOption("#filter","All")
                    assert.equal(await screen.locator("#equipment tbody tr").count(),74)
                    await screen.fill("#search","thomas")
                    assert.equal(await screen.locator("#equipment tbody tr").count(),2)
                    await screen.fill("#search","")
                    await screen.selectOption("#filter","Diesel")
                    await screen.selectOption("#order","Weight")
                    assert.equal(await screen.locator("#equipment tbody tr").count(),4)
                }
                if (view==="gallery") {
                    const first=screen.locator("figure .photo").first()
                    await first.click()
                    const before=await screen.innerText("#caption")
                    await screen.keyboard.press("ArrowRight")
                    assert.notEqual(before,await screen.innerText("#caption"))
                    await screen.keyboard.press("Escape")
                    assert(!(await visible("#lightbox")))
                }
                await screen.evaluate(()=>window.scrollTo(0,0))
                await capture(view+"-"+width)
            }
            await pick("017")
            await tab("engine")
            assert.match(await screen.innerText("main"),/Helper required/i)
            for (const [id,lb,service,emergency] of [["017","720,350","186.6","141.1"], ["057","856,600","183.2","137.8"]]) {
                await pick(id)
                const text = await screen.innerText("main")
                assert(text.includes("Seven coaches between the engines"))
                assert(text.includes(lb+" lb") && text.includes(service+" ft") && text.includes(emergency+" ft"))
                assert(text.includes("64 psi") && text.includes("77 psi"))
                await extents("Event train "+id)
                if(id==="057") await capture("event-"+width)
            }
            await pick("017")
            await screen.locator("button[data-unit]").first().click()
            assert.equal(await screen.inputValue("#engine"),"stock-093")
            await tab("motion")
            await extents("Diesel")
            assert.match(await screen.innerText("main"),/800/)
            await pick("057")
            await tab("roster")
            await screen.selectOption("#filter","Cars")
            await screen.locator('[data-choose="stock-028"]').click()
            assert.equal(await screen.inputValue("#engine"),"stock-094")
            assert.equal(await screen.inputValue("#cars"),"stock-028")
            console.log(width,"px ×",views.length,"pages")
        }
        if (full) {
            await screen.setViewportSize({width:1280,height:900})
            const result = await screen.evaluate(()=>{
                const select=document.getElementById("engine"), items=[...select.options].map(x=>x.value)
                const pick=(sel,v)=>{sel.value=v;sel.dispatchEvent(new Event("change",{bubbles:true}))}
                const tab=key=>document.querySelector('[data-page="'+key+'"]').click()
                let count=0, traces=0
                for (const id of items) {
                    tab("engine")
                    pick(select,id)
                    if(!document.querySelector("h1")) throw Error(id+" title")
                    const photo = document.querySelector(".hero [data-photo]")?.dataset.photo
                    const wanted = ({"stock-017":"Replica-tow","stock-057":"Percy-helper"})[id] || id
                    if(photo!==wanted) throw Error(id+" exterior "+photo)
                    tab("loads")
                    if(document.getElementById("cars")) {
                        const sel=document.getElementById("cars")
                        for(const item of sel.options) {
                            pick(sel,item.value)
                            if(!document.getElementById("comp").innerText.includes("Emergency")) throw Error(id+" brake results")
                            count++
                        }
                        tab("line")
                        for(const leg of ["home","outbound"]) {
                            document.querySelector('[data-leg="'+leg+'"]').click()
                            const variable=document.getElementById("metric")
                            for(const opt of variable.options) {
                                pick(variable,opt.value)
                                const svg=document.getElementById("trace")
                                if(!svg || /NaN|undefined/.test(svg.outerHTML)) throw Error(id+" plot")
                                traces++
                            }
                        }
                    }
                    tab("motion")
                    const body=document.querySelector("main").innerText
                    if(/NaN|undefined/.test(body) || !body.includes("Wheel travel on straight track")) throw Error(id+" motion")
                }
                return {count,traces}
            })
            assert.deepEqual(result,{count:812,traces:928})
            await tab("gallery")
            const decoded=await screen.locator("[data-photo] img").evaluateAll(async nodes=>{
                // Load in batches so a small screen need not allocate every full image at once.
                for (let i=0;i<nodes.length;i+=6) {
                    await Promise.all(nodes.slice(i,i+6).map(async img=>{
                        img.loading="eager"
                        await img.decode()
                        if (!img.naturalWidth || !img.alt) throw Error("missing Studio image")
                    }))
                }
                return nodes.length
            })
            assert(decoded>=60)
            console.log("Every load, all 928 route plots and "+decoded+" Studio images passed")
        }
        assert.deepEqual(errors,[])
        console.log("No external requests, overflow, broken visible images or browser errors")
    } finally {
        await browser.close()
    }
}
test().catch(err=>{console.error(err);process.exitCode=1})
