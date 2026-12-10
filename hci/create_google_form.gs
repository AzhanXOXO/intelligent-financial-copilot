/**
 * Builds the "Copilot Usability Feedback" Google Form (about 1.5–2 minutes to fill in).
 *
 * How to use:
 *  1. Open https://script.google.com  →  New project
 *  2. Delete the sample code, paste this whole file, click Save
 *  3. Choose function "createCopilotForm" and click Run (allow the permissions once)
 *  4. Open View → Logs (Execution log): it shows the edit link and the share link
 */
function createCopilotForm() {
  var form = FormApp.create('Copilot App: Quick Usability Feedback');
  form.setDescription(
    'Thanks for trying "Intelligent Financial Copilot", a student money-tracking app. ' +
    'This takes about 2 minutes. It is anonymous and used only for an HCI university project. ' +
    'Please answer right after using the app.'
  );
  form.setProgressBar(true);
  form.setCollectEmail(false);
  form.setLimitOneResponsePerUser(false);
  form.setConfirmationMessage('Thank you! Your feedback will help improve the design.');

  var agree = ['Strongly disagree', 'Disagree', 'Neutral', 'Agree', 'Strongly agree'];

  // ---- Section 1: About you ----
  form.addSectionHeaderItem().setTitle('About you');

  form.addMultipleChoiceItem()
    .setTitle('Age group')
    .setChoiceValues(['Under 18', '18–22', '23–30', '31–45', '46+'])
    .setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('How do you track your money today?')
    .setChoiceValues(['I don\'t track it', 'In my head / notes', 'Notebook or Excel', 'Another app'])
    .setRequired(true);

  // ---- Section 2: Tasks ----
  form.addPageBreakItem().setTitle('Using the app');

  form.addCheckboxItem()
    .setTitle('Which tasks could you finish WITHOUT help? (tick all)')
    .setChoiceValues([
      'Sign up / log in',
      'Add an expense',
      'Find and edit a transaction',
      'Set a budget',
      'See which category I spent most on',
      'Change dark mode or currency'
    ]);

  form.addMultipleChoiceItem()
    .setTitle('About how long did adding one expense take?')
    .setChoiceValues(['Under 30 seconds', '30–60 seconds', '1–2 minutes', 'More than 2 minutes', 'I could not do it'])
    .setRequired(true);

  // ---- Section 3: System Usability Scale (SUS) ----
  form.addPageBreakItem()
    .setTitle('Your experience')
    .setHelpText('Choose one answer per row.');

  form.addGridItem()
    .setTitle('System Usability Scale')
    .setRows([
      '1. I would like to use this app frequently.',
      '2. I found the app unnecessarily complex.',
      '3. I thought the app was easy to use.',
      '4. I would need help from a technical person to use this app.',
      '5. The features of the app were well integrated.',
      '6. There was too much inconsistency in the app.',
      '7. Most people would learn to use this app very quickly.',
      '8. I found the app very awkward to use.',
      '9. I felt very confident using the app.',
      '10. I needed to learn a lot before I could get going.'
    ])
    .setColumns(agree)
    .setRequired(true);

  form.addGridItem()
    .setTitle('Design & accessibility')
    .setRows([
      'Text size and colours were easy to read.',
      'Icons and labels clearly told me what they do.',
      'When something went wrong, the message helped me fix it.',
      'Animations felt smooth and did not distract me.'
    ])
    .setColumns(agree)
    .setRequired(true);

  form.addScaleItem()
    .setTitle('Overall, how satisfied are you with the app?')
    .setBounds(1, 5)
    .setLabels('Not at all', 'Very satisfied')
    .setRequired(true);

  form.addParagraphTextItem()
    .setTitle('One thing you would change or add (optional)');

  Logger.log('Edit link:  ' + form.getEditUrl());
  Logger.log('Share link: ' + form.getPublishedUrl());
}

/*
 * SUS scoring (for your report):
 *   Map answers: Strongly disagree=1 … Strongly agree=5.
 *   Odd rows (1,3,5,7,9):  score = answer − 1
 *   Even rows (2,4,6,8,10): score = 5 − answer
 *   SUS = (sum of the 10 scores) × 2.5   → 0 to 100.  Above 68 = above average.
 */
