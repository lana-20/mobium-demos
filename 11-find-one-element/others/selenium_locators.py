"""Demo 11's web list through Selenium: classic find_element and
find_elements, then WebDriver BiDi's browsingContext.locateNodes with each
locator type. Each click is followed by the page's own line.

    python3 selenium_locators.py ../vibium/table.html
"""
import pathlib, sys
from selenium import webdriver
from selenium.webdriver.common.by import By

url = pathlib.Path(sys.argv[1]).resolve().as_uri()
opts = webdriver.ChromeOptions()
opts.add_argument("--headless=new")
opts.enable_bidi = True
d = webdriver.Chrome(options=opts)
d.get(url)
line = lambda: d.find_element(By.CSS_SELECTOR, "[data-testid=tableOutcome]").text

def t(label, fn):
    try:
        print(f"{label}\n  {fn()}")
    except Exception as e:
        print(f"{label}\n  error: {type(e).__name__}: {str(e).splitlines()[0][:200]}")

t('find_elements(By.CSS_SELECTOR, "[data-testid=deleteBtn]")', lambda: f"{len(d.find_elements(By.CSS_SELECTOR, '[data-testid=deleteBtn]'))} elements")
def click(by, sel):
    d.find_element(by, sel).click(); return line()
t('find_element(By.CSS_SELECTOR, "[data-testid=deleteBtn]").click()', lambda: click(By.CSS_SELECTOR, "[data-testid=deleteBtn]"))
t('find_element(By.XPATH, "//button[.=\'More\']").click()', lambda: click(By.XPATH, "//button[.='More']"))
t('find_element(By.XPATH, "//li[span=\'Item 5\']/button[.=\'Delete\']").click()', lambda: click(By.XPATH, "//li[span='Item 5']/button[.='Delete']"))
t('find_element(By.XPATH, "//li[span=\'Item 8\']/button[.=\'More\']").click()', lambda: click(By.XPATH, "//li[span='Item 8']/button[.='More']"))

ctx = d.current_window_handle
bc = d.browsing_context
def nodes(loc, n=None):
    r = bc.locate_nodes(context=ctx, locator=loc, max_node_count=n)
    return f"{len(r)} nodes"
t('locateNodes {type: "css", value: "[data-testid=deleteBtn]"}', lambda: nodes({"type": "css", "value": "[data-testid=deleteBtn]"}))
t('locateNodes {type: "accessibility", value: {role: "button", name: "Delete"}}', lambda: nodes({"type": "accessibility", "value": {"role": "button", "name": "Delete"}}))
t('locateNodes {type: "innerText", value: "Item"}  (matchType full)', lambda: nodes({"type": "innerText", "value": "Item"}))
t('locateNodes {type: "innerText", value: "Item", matchType: "partial"}', lambda: nodes({"type": "innerText", "value": "Item", "matchType": "partial"}))
t('locateNodes {type: "xpath", value: "//button[.=\'More\']"}, maxNodeCount: 1', lambda: nodes({"type": "xpath", "value": "//button[.='More']"}, 1))
d.quit()
