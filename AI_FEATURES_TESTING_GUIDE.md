# AI Features - Quick Start Testing Guide

## 🚀 Quick Test Checklist

### Pre-Testing Setup
- [ ] Flutter project compiles without errors
- [ ] Dependencies installed (http package)
- [ ] Groq API key configured
- [ ] Android/iOS emulator running or device connected

### Step-by-Step Testing

---

## Test 1: Navigate to Dashboard

**Objective:** Verify athlete dashboard shows new AI buttons

**Steps:**
1. Run: `flutter run`
2. Login as athlete
3. Navigate to home dashboard
4. Look for "Assistant IA" section at bottom
5. Verify 2 buttons present: "Calculer les Calories" and "Ask Me"

**Expected Result:** ✅ Both buttons visible with emoji

---

## Test 2: Calorie Calculator - Basic Flow

**Objective:** Test basic calorie calculation functionality

**Steps:**
1. Tap "Calculer les Calories" button
2. Verify page loads with dish grid
3. Search "chicken" in search bar
4. Verify results filter correctly
5. Tap on "Chicken Breast" card
6. Verify card turns green (selected)
7. Tap on "White Rice" card
8. Verify both cards are selected
9. Tap "Calculer les calories" button
10. Wait 3-5 seconds for result
11. Verify result displays in green container
12. Verify contains calorie information

**Expected Result:** ✅ Results show calorie breakdown

---

## Test 3: Calorie Calculator - Search

**Objective:** Test search filtering functionality

**Steps:**
1. On Calorie Calculator page
2. Type "vegetables" in search bar
3. Verify only vegetable dishes show
4. Clear search
5. Type "salmon"
6. Verify only salmon shows
7. Clear search completely
8. Verify all 40+ dishes reappear

**Expected Result:** ✅ Search filters work accurately

---

## Test 4: Calorie Calculator - Deselect

**Objective:** Test item deselection

**Steps:**
1. Select 3 dishes
2. Verify count shows "Plats sélectionnés (3)"
3. Click X on one chip
4. Verify dish deselects in grid
5. Verify count updates to (2)
6. Click dish card again to deselect
7. Verify count updates to (1)

**Expected Result:** ✅ Deselection works smoothly

---

## Test 5: Calorie Calculator - Empty State

**Objective:** Test behavior with no selections

**Steps:**
1. On Calorie Calculator page
2. Verify "Calculer les calories" button is disabled (grayed)
3. Select a dish
4. Verify button becomes enabled (green)
5. Deselect all dishes
6. Verify button becomes disabled again

**Expected Result:** ✅ Button properly enables/disables

---

## Test 6: Ask Me - Page Load

**Objective:** Verify Ask Me page loads correctly

**Steps:**
1. Navigate to home dashboard
2. Tap "Ask Me" button
3. Verify page loads with:
   - Welcome header with gradient
   - 6 suggestion chips visible
   - Text input area
   - "Obtenir une réponse" button (disabled)

**Expected Result:** ✅ All elements load correctly

---

## Test 7: Ask Me - Suggestion Chips

**Objective:** Test quick-access suggestion buttons

**Steps:**
1. On Ask Me page
2. Tap "💪 Musculation" chip
3. Verify question auto-fills: "Comment bien débuter la musculation?"
4. Tap "🏃 Cardio" chip
5. Verify question changes to: "Quel est le meilleur programme de cardio?"
6. Tap "🥗 Nutrition" chip
7. Verify question changes to nutrition question
8. Verify "Obtenir une réponse" button is now ENABLED (blue)

**Expected Result:** ✅ Chips populate question and enable button

---

## Test 8: Ask Me - Custom Question

**Objective:** Test custom question input

**Steps:**
1. On Ask Me page
2. Clear text area (if has text)
3. Verify "Obtenir une réponse" button is DISABLED (grayed)
4. Type "How to build leg muscle?"
5. Verify button is ENABLED (blue)
6. Type more characters
7. Verify button remains enabled
8. Clear all text
9. Verify button becomes DISABLED again

**Expected Result:** ✅ Button enables/disables based on input

---

## Test 9: Ask Me - API Call

**Objective:** Test API integration and response

**Steps:**
1. On Ask Me page
2. Type question: "What's the best way to lose weight?"
3. Tap "Obtenir une réponse" button
4. Verify loading spinner appears
5. Wait 3-5 seconds for API response
6. Verify spinner disappears
7. Verify answer appears in blue container with lightbulb icon
8. Verify "Nouvelle question" button appears

**Expected Result:** ✅ API responds with answer, no errors

---

## Test 10: Ask Me - New Question

**Objective:** Test reset functionality

**Steps:**
1. After getting an answer
2. Tap "Nouvelle question" button
3. Verify text area clears
4. Verify answer container disappears
5. Verify button returns to initial state
6. Verify "Obtenir une réponse" button is DISABLED

**Expected Result:** ✅ Page resets to initial state

---

## Test 11: Navigation - Back Button

**Objective:** Verify navigation back to dashboard

**Steps:**
1. On Calorie Calculator page
2. Tap Android back button / iOS back gesture
3. Verify navigates back to dashboard
4. Tap "Ask Me" button
5. Tap back button
6. Verify navigates back to dashboard

**Expected Result:** ✅ Navigation works smoothly

---

## Test 12: Error Handling

**Objective:** Test error scenarios

**Steps:**
1. Turn OFF internet connection
2. On Calorie Calculator: select dish and calculate
3. Verify error message appears in result container
4. Turn ON internet connection
5. Try again
6. Verify works normally
7. Repeat on Ask Me page

**Expected Result:** ✅ Errors handled gracefully with messages

---

## Test 13: Loading States

**Objective:** Verify loading indicators

**Steps:**
1. On Calorie Calculator
2. Select dishes and tap Calculate
3. Verify spinner appears in button
4. Verify button text says "Calcul en cours..."
5. Wait for result
6. Repeat on Ask Me page
7. Verify same behavior

**Expected Result:** ✅ Loading states display correctly

---

## Test 14: Response Display

**Objective:** Test result formatting

**Steps:**
1. On Calorie Calculator
2. Select 3-4 dishes
3. Get result
4. Verify result is readable with line breaks
5. Verify contains calorie numbers
6. On Ask Me page
7. Ask question
8. Verify answer is properly formatted
9. Verify contains actionable advice

**Expected Result:** ✅ Responses well-formatted and readable

---

## Test 15: Multiple Calculations

**Objective:** Test repeated calculations

**Steps:**
1. On Calorie Calculator
2. Select dishes and calculate → Get result 1
3. Select different dishes → Calculate → Get result 2
4. Verify each result is different
5. Repeat process 3+ times
6. Verify no errors or crashes
7. Repeat on Ask Me page

**Expected Result:** ✅ Multiple calls work without issues

---

## Test 16: UI Responsiveness

**Objective:** Test on different screen sizes

**Steps:**
1. Test on small phone (320px)
2. Verify UI doesn't break
3. Test on regular phone (360px+)
4. Verify layout looks good
5. Test on large phone (480px+)
6. Verify spacing is appropriate
7. Test on tablet
8. Verify still looks professional

**Expected Result:** ✅ UI responsive on all sizes

---

## Test 17: Dish Grid Rendering

**Objective:** Test grid display

**Steps:**
1. On Calorie Calculator
2. Verify 40+ dishes load
3. Scroll through entire list
4. Verify all dishes have:
   - Emoji icon
   - Dish name
   - Description
5. Verify no duplicate dishes
6. Verify grid is 2 columns

**Expected Result:** ✅ All dishes display correctly

---

## Test 18: Button States

**Objective:** Test button enable/disable states

**Steps:**
1. Calorie Calculator:
   - [ ] Calculate button disabled initially
   - [ ] Calculate button enabled when dishes selected
   - [ ] Calculate button shows spinner during API call
   - [ ] Calculate button disabled during API call

2. Ask Me:
   - [ ] Send button disabled initially
   - [ ] Send button enabled with question text
   - [ ] Send button shows spinner during API call
   - [ ] Send button disabled during API call

**Expected Result:** ✅ All button states work correctly

---

## Test 19: API Timeout

**Objective:** Test handling of slow API

**Steps:**
1. On Ask Me page
2. Ask complex multi-part question
3. Wait up to 10 seconds
4. Verify answer eventually loads
5. If timeout, verify error message

**Expected Result:** ✅ Handles delays gracefully

---

## Test 20: Dashboard Integration

**Objective:** Verify seamless dashboard integration

**Steps:**
1. Open dashboard
2. Verify "Assistant IA" section at bottom
3. Verify both buttons have:
   - [ ] Correct emoji
   - [ ] Readable text
   - [ ] Proper spacing
   - [ ] Working tap detection
4. Verify section doesn't interfere with other dashboard elements
5. Scroll dashboard to verify layout is clean

**Expected Result:** ✅ Perfect dashboard integration

---

## 🐛 Bug Report Template

If you encounter issues, use this template:

```
TITLE: [Brief description]

ENVIRONMENT:
- Device: [Phone model / Emulator]
- OS: [Android / iOS version]
- Flutter version: [x.x.x]

STEPS TO REPRODUCE:
1. ...
2. ...
3. ...

EXPECTED RESULT:
...

ACTUAL RESULT:
...

SCREENSHOTS/LOGS:
[Attach if possible]
```

---

## ✅ Final Verification

Before marking as COMPLETE:

- [ ] All 20 tests passed
- [ ] No crashes or errors
- [ ] API responses working
- [ ] UI looks professional
- [ ] Navigation smooth
- [ ] Error handling graceful
- [ ] Loading indicators working
- [ ] Results readable
- [ ] Button states correct
- [ ] No performance issues

---

## 📊 Test Summary

| Test # | Feature | Status | Notes |
|--------|---------|--------|-------|
| 1 | Dashboard Integration | ✅/❌ | |
| 2 | Calorie Basic Flow | ✅/❌ | |
| 3 | Search Filtering | ✅/❌ | |
| 4 | Deselection | ✅/❌ | |
| 5 | Empty State | ✅/❌ | |
| 6 | Ask Me Load | ✅/❌ | |
| 7 | Suggestion Chips | ✅/❌ | |
| 8 | Custom Input | ✅/❌ | |
| 9 | API Integration | ✅/❌ | |
| 10 | Reset Function | ✅/❌ | |
| 11 | Navigation | ✅/❌ | |
| 12 | Error Handling | ✅/❌ | |
| 13 | Loading States | ✅/❌ | |
| 14 | Response Format | ✅/❌ | |
| 15 | Multiple Calls | ✅/❌ | |
| 16 | Responsiveness | ✅/❌ | |
| 17 | Grid Rendering | ✅/❌ | |
| 18 | Button States | ✅/❌ | |
| 19 | Timeout Handling | ✅/❌ | |
| 20 | Dashboard Layout | ✅/❌ | |

**Overall Status:** ✅ PASS / ❌ NEEDS FIXES

---

## 🎯 Performance Baseline

Record these metrics for comparison:

| Metric | Value | Device |
|--------|-------|--------|
| Page Load Time | ___ ms | |
| First Result Time | ___ s | |
| Search Response | ___ ms | |
| Grid Render | ___ ms | |
| Memory Usage | ___ MB | |

---

## 💡 Tips for Testing

1. **Clear Cache:** `flutter clean` before testing
2. **Hot Reload:** Use hot reload for UI tweaks
3. **Multiple Devices:** Test on at least 2 devices
4. **Slow Network:** Use DevTools network throttling
5. **Offline:** Test airplane mode scenarios
6. **Monitor Logs:** Check `flutter logs` for errors

---

**Last Updated:** January 2024  
**Version:** 1.0  
**Status:** Ready for Testing ✅
