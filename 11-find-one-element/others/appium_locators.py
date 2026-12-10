"""Appium on MobiumApp's Table Demo: each locator strategy, what it finds,
and which row a tap on it reached, by the app's own line.

    python3 appium_locators.py android <emulator-serial>
    python3 appium_locators.py ios <simulator-udid>

Needs an Appium server on 127.0.0.1:4723 with the UiAutomator2 and
XCUITest drivers, and MobiumApp on the device.
"""
import sys
import time
import warnings

# The deprecated UiSelector strategy is used only to scroll to the demo.
warnings.filterwarnings("ignore", category=DeprecationWarning)

from appium import webdriver
from appium.options.android import UiAutomator2Options
from appium.options.ios import XCUITestOptions
from appium.webdriver.common.appiumby import AppiumBy as By

platform, udid = sys.argv[1], sys.argv[2]
ios = platform == "ios"
APP = "dev.mobium.mobiumapp"
if ios:
    o = XCUITestOptions(); o.udid = udid; o.bundle_id = APP
else:
    o = UiAutomator2Options(); o.udid = udid; o.app_package = APP
    o.app_activity = ".MainActivity"
o.no_reset = True
o.new_command_timeout = 300
d = webdriver.Remote("http://127.0.0.1:4723", options=o)
d.implicitly_wait(0)


def line():
    if ios:
        return d.find_element(By.ACCESSIBILITY_ID, "tableOutcome").text
    # UiAutomator2 prefixes a bare ID with the app's package; a React
    # Native testID has none, so the line is read by its resource-id.
    return d.find_element(By.ANDROID_PREDICATE, "resource-id == 'tableOutcome'").text


def t(label, fn):
    try:
        print(f"{label}\n  {fn()}")
    except Exception as e:
        msg = (getattr(e, "msg", None) or str(e)).splitlines()[0][:180]
        print(f"{label}\n  error: {type(e).__name__}: {msg}")


def tap(by, sel):
    d.find_element(by, sel).click()
    time.sleep(1.5)
    return line()


def count(by, sel):
    return f"{len(d.find_elements(by, sel))} elements"


try:
    d.terminate_app(APP); d.activate_app(APP); time.sleep(2)
    if ios:
        d.execute_script("mobile: scroll", {"direction": "down", "predicateString": "label == 'Table Demo'"})
        d.find_element(By.IOS_PREDICATE, "label == 'Table Demo'").click()
    else:
        d.find_element(By.ANDROID_UIAUTOMATOR,
                       'new UiScrollable(new UiSelector().scrollable(true)).scrollIntoView(new UiSelector().text("Table Demo"))').click()
    time.sleep(2)
    print(f"# Appium on {'iOS simulator' if ios else 'Android emulator'}, the app's line: {line()!r}")

    t('find_elements(ACCESSIBILITY_ID, "More")', lambda: count(By.ACCESSIBILITY_ID, "More"))
    t('find_element(ACCESSIBILITY_ID, "More").click()', lambda: tap(By.ACCESSIBILITY_ID, "More"))
    t('find_elements(ACCESSIBILITY_ID, "rowMore")', lambda: count(By.ACCESSIBILITY_ID, "rowMore"))
    t('find_elements(ID, "rowMore")', lambda: count(By.ID, "rowMore"))
    t('find_element(ID, "rowDelete").click()', lambda: tap(By.ID, "rowDelete"))
    if not ios:
        t('find_element(ANDROID_PREDICATE, "resource-id == \'rowDelete\'").click()',
          lambda: tap(By.ANDROID_PREDICATE, "resource-id == 'rowDelete'"))
    button = "XCUIElementTypeButton" if ios else "android.widget.Button"
    t(f'find_elements(CLASS_NAME, "{button}")', lambda: count(By.CLASS_NAME, button))
    if ios:
        t('find_element(IOS_CLASS_CHAIN, "**/XCUIElementTypeButton[`label == \'Delete\'`][3]").click()',
          lambda: tap(By.IOS_CLASS_CHAIN, "**/XCUIElementTypeButton[`label == 'Delete'`][3]"))
        t('find_element(IOS_PREDICATE, "label == \'More\'").click()', lambda: tap(By.IOS_PREDICATE, "label == 'More'"))
        x8 = "//*[@name='Item 8']/following-sibling::*[@label='More'][1]"
    else:
        t('find_element(ANDROID_CLASS_CHAIN, "**/*[`content-desc == \'Delete\'`][3]").click()',
          lambda: tap(By.ANDROID_CLASS_CHAIN, "**/*[`content-desc == 'Delete'`][3]"))
        t('find_element(ANDROID_PREDICATE, "content-desc == \'More\'").click()', lambda: tap(By.ANDROID_PREDICATE, "content-desc == 'More'"))
        x8 = "//*[@text='Item 8']/following-sibling::*[@content-desc='More'][1]"
    t(f'find_element(XPATH, "{x8}").click()', lambda: tap(By.XPATH, x8))
finally:
    d.quit()
