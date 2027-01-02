// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String helloUser(String userName) {
    return 'Hello, $userName! 👋';
  }

  @override
  String get readyToLearn => 'Ready to learn today?';

  @override
  String get dayStreak => 'Day Streak';

  @override
  String get stars => 'Stars';

  @override
  String get lessons => 'Lessons';

  @override
  String get continueLearning => 'Continue Learning';

  @override
  String get pickUpWhereLeftOff => 'Pick up where you left off';

  @override
  String percentComplete(int percent) {
    return '$percent% Complete';
  }

  @override
  String get dailyQuiz => 'Daily Quiz';

  @override
  String get practice => 'Practice';

  @override
  String get explore => 'Explore';

  @override
  String get chooseCategory => 'Choose a category';

  @override
  String lessonsCount(int count) {
    return '$count lessons';
  }

  @override
  String get settings => 'Settings';

  @override
  String get customizeExperience => 'Customize your learning experience';

  @override
  String get appearance => 'Appearance';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get scriptDisplay => 'Script Display';

  @override
  String get scriptMode => 'Script Mode';

  @override
  String get appLanguage => 'App Language';

  @override
  String get chooseLanguage => 'Choose Language';

  @override
  String get english => 'English';

  @override
  String get languageChanged => 'Language updated';

  @override
  String get sound => 'Sound';

  @override
  String get soundEffects => 'Sound Effects';

  @override
  String get playSoundsForActions => 'Play sounds for actions';

  @override
  String get dangerZone => 'Danger Zone';

  @override
  String get resetProgress => 'Reset Progress';

  @override
  String get clearAllLearningData => 'Clear all learning data';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get deleteAccountSubtitle => 'Permanently delete your account';

  @override
  String get legal => 'Legal';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicySubtitle =>
      'How account and learning data are handled';

  @override
  String get termsOfUse => 'Terms Of Use';

  @override
  String get termsOfUseSubtitle => 'Rules for learners, accounts, and content';

  @override
  String get chooseTheme => 'Choose Theme';

  @override
  String get systemDefault => 'System default';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get olChikiOnly => 'Ol Chiki only';

  @override
  String get latinOnly => 'Latin only';

  @override
  String get bothScripts => 'Both scripts';

  @override
  String get cancel => 'Cancel';

  @override
  String get reset => 'Reset';

  @override
  String get resetProgressWarning =>
      'This will clear all your progress, stars, and streaks. This action cannot be undone.';

  @override
  String get deleteAccountWarning =>
      'This will permanently delete your account and all associated data. This action cannot be undone.\n\nYour progress, settings, and personal information will be permanently removed.';

  @override
  String get deletePermanently => 'Delete Permanently';

  @override
  String failedToDeleteAccount(String message) {
    return 'Failed to delete account: $message';
  }

  @override
  String get signInWithEmail => 'Sign In with Email';

  @override
  String get magicCodeDescription =>
      'We\'ll send you a magic code to verify your identity. No password needed!';

  @override
  String get emailAddress => 'Email Address';

  @override
  String get emailHint => 'learner@example.com';

  @override
  String get sendCode => 'Send Code';

  @override
  String get continueWithoutAccount => 'Continue without an account';

  @override
  String get enterVerificationCode => 'Enter Verification Code';

  @override
  String codeSentTo(String email) {
    return 'We sent a code to $email';
  }

  @override
  String get verificationCode => 'Verification Code';

  @override
  String get enterCodeFromEmail => 'Enter code from email';

  @override
  String get verifyAndContinue => 'Verify & Continue';

  @override
  String resendCodeIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get resendCode => 'Resend code';

  @override
  String get validEmailError => 'Please enter a valid email address';

  @override
  String get enterCodeError => 'Please enter the verification code';

  @override
  String get sessionExpired => 'Session expired. Please resend the code.';

  @override
  String get errorCopiedToClipboard => 'Error copied to clipboard';

  @override
  String get skip => 'Skip';

  @override
  String get quiz => 'Quiz';

  @override
  String get noQuestionsYet => 'No questions yet';

  @override
  String get goBack => 'Go Back';

  @override
  String get continueButton => 'Continue';

  @override
  String get wellDone => 'Well Done!';

  @override
  String get keepPracticing => 'Keep Practicing';

  @override
  String youScored(int score, int total) {
    return 'You scored $score out of $total';
  }

  @override
  String plusStars(int count) {
    return '+$count Stars';
  }

  @override
  String get aboutThisLesson => 'About this lesson';

  @override
  String get completeLesson => 'Complete Lesson';

  @override
  String get lettersToLearn => 'Letters to Learn';

  @override
  String get numbersToLearn => 'Numbers to Learn';

  @override
  String get vocabulary => 'Vocabulary';

  @override
  String get commonPhrases => 'Common Phrases';

  @override
  String get content => 'Content';

  @override
  String get takeAQuiz => 'Take a Quiz';

  @override
  String get testYourKnowledge => 'Test your knowledge now!';

  @override
  String get noLettersAvailable => 'No letters available yet';

  @override
  String get noNumbersAvailable => 'No numbers available yet';

  @override
  String get noWordsAvailable => 'No words available yet';

  @override
  String get noSentencesAvailable => 'No sentences available yet';

  @override
  String get noLessonsAvailable => 'No lessons available';

  @override
  String joharUser(String userName) {
    return 'Johar, $userName!';
  }

  @override
  String dailyProgressPercent(int percent) {
    return 'Daily Progress: $percent%';
  }

  @override
  String get milestones => 'Milestones';

  @override
  String get learningTime => 'Learning Time';

  @override
  String get time => 'Time';

  @override
  String get resumeJourney => 'RESUME JOURNEY';

  @override
  String get testYourKnowledgeTitle => 'Test Your\nKnowledge!';

  @override
  String quizzesAvailable(int count) {
    return '$count Quizzes Available';
  }

  @override
  String get start => 'START';

  @override
  String get discover => 'DISCOVER';

  @override
  String get couldNotLoadPaths => 'Could not load learning paths';

  @override
  String get yourStats => 'YOUR STATS';

  @override
  String get skillsMastery => 'SKILLS MASTERY';

  @override
  String get quizAnalysis => 'QUIZ ANALYSIS';

  @override
  String get account => 'ACCOUNT';

  @override
  String get editName => 'Edit Name';

  @override
  String get share => 'Share';

  @override
  String get comingSoon => 'Coming soon!';

  @override
  String get chooseYourAvatar => 'Choose Your Avatar';

  @override
  String get backgroundColor => 'Background Color';

  @override
  String get avatarEmoji => 'Avatar Emoji';

  @override
  String get rhymes => 'Bakhed';

  @override
  String get santali => 'Santali';

  @override
  String get unlockMagic => 'Unlock the magic of stories & songs';

  @override
  String get all => 'All';

  @override
  String get discoverMore => 'DISCOVER MORE';

  @override
  String get moreComing => 'More coming soon! ✨';

  @override
  String get couldNotLoadRhymes => 'Could not load bakhed';

  @override
  String get checkConnection => 'Check your connection and try again';

  @override
  String get featured => 'FEATURED';

  @override
  String get listenNow => 'Listen now';

  @override
  String get pause => 'Pause';

  @override
  String get getStarted => 'Get Started';

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'Error';

  @override
  String get retry => 'Retry';

  @override
  String get undo => 'Undo';

  @override
  String get clear => 'Clear';

  @override
  String get tryAgain => 'Try Again';

  @override
  String get replayAnimation => 'Replay Animation';

  @override
  String get sentences => 'Sentences';

  @override
  String get noSentencesFound => 'No sentences found';

  @override
  String get noQuestionsFound => 'No questions found.';

  @override
  String get streakActiveTitle => 'Weekly Streak Active';

  @override
  String get streakIdleTitle => 'Start Your Streak';

  @override
  String get streakActiveSubtitle => 'Keep learning to grow your flame!';

  @override
  String get streakIdleSubtitle => 'Complete any activity to light your flame!';

  @override
  String get streakStartLearning => 'Start learning';

  @override
  String streakDaysBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String streakFooterActive(int count, int total) {
    return 'You practiced $count of $total days this week. Keep it up!';
  }

  @override
  String get streakFooterIdle =>
      'No practice yet this week — pick any activity to begin!';

  @override
  String streakWeekSemantics(int count, int total) {
    return 'This week: practiced $count of $total days';
  }

  @override
  String get dayDetailNoActivity => 'No activity recorded';

  @override
  String get dayDetailPracticeSession => 'Practice session';

  @override
  String get dayDetailStreakDay => 'Streak day';

  @override
  String get dayDetailQuiz => 'Quiz';

  @override
  String get dayUpcoming => 'upcoming';

  @override
  String get dayPracticed => 'practiced';

  @override
  String get dayNotPracticed => 'not practiced';

  @override
  String milestoneLevelProgressCaption(String from, String to) {
    return 'Level progress · $from → $to';
  }

  @override
  String get homeDiscover => 'DISCOVER';

  @override
  String get homeSwipeHint => 'SWIPE';

  @override
  String get homeExploreHint => 'EXPLORE';

  @override
  String get guestSignInCta => 'Sign in to save your progress';

  @override
  String get nbaBadgeStartHere => 'START HERE';

  @override
  String get nbaTitleFirstLetters => 'Learn your first Ol Chiki letters';

  @override
  String get nbaSubFirstLetters =>
      'Begin with the basic alphabet and unlock Santali writing.';

  @override
  String get nbaCtaBeginLesson => 'Begin Lesson';

  @override
  String get nbaBadgeNextStep => 'NEXT STEP';

  @override
  String get nbaTitleNumbers => 'Practice Santali numbers';

  @override
  String get nbaSubNumbers =>
      'Build confidence with everyday counting and number words.';

  @override
  String get nbaCtaPracticeNumbers => 'Practice Numbers';

  @override
  String get nbaBadgeMistakes => 'PRACTICE NEEDED';

  @override
  String get nbaTitleMistakes => 'Transform mistakes into wisdom';

  @override
  String nbaSubMistakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count questions to review and master.',
      one: 'You have 1 question to review and master.',
    );
    return '$_temp0';
  }

  @override
  String get nbaCtaReviewMistakes => 'Review Mistakes';

  @override
  String get nbaBadgeStreakRisk => 'STREAK RISK';

  @override
  String get nbaTitleStreakRisk => 'Keep your daily momentum';

  @override
  String nbaSubStreakRisk(int count) {
    return 'One quick quiz or lesson will secure your $count day streak today.';
  }

  @override
  String get nbaCtaQuickReview => 'Quick Review';

  @override
  String get nbaBadgeTryBakhed => 'TRY BAKHED';

  @override
  String get nbaTitleTryBakhed => 'Listen to a cultural rhyme';

  @override
  String get nbaSubTryBakhed =>
      'Immerse yourself in beautiful Santali oral poetry for 30s.';

  @override
  String get nbaCtaListenNow => 'Listen Now';

  @override
  String get nbaBadgeAllDone => 'ALL COMPLETE';

  @override
  String get nbaTitleAllDone => 'You finished everything — brilliant!';

  @override
  String get nbaSubAllDone =>
      'New lessons are on the way. Revisit Bakhed or review anytime.';

  @override
  String get nbaCtaExploreBakhed => 'Explore Bakhed';

  @override
  String get hindi => 'Hindi';

  @override
  String get bengali => 'Bengali';

  @override
  String get odia => 'Odia';

  @override
  String get teachingLanguage => 'Teaching Language';

  @override
  String get teachingLanguageSubtitle => 'Used for meanings and explanations';

  @override
  String get lessonAudioMode => 'Lesson Audio';

  @override
  String get lessonAudioModeSubtitle =>
      'Choose how Santali and translation audio play';

  @override
  String get onboardingStepLanguageTitle =>
      'Which language do you understand best?';

  @override
  String get onboardingStepProficiencyTitle => 'How much Santali do you know?';

  @override
  String get onboardingStepGoalsTitle => 'What do you want to achieve?';

  @override
  String get onboardingStepGoalsSubtitle =>
      'Pick one or more — we\'ll personalize your path.';

  @override
  String get onboardingStepAudioTitle => 'How should lesson audio play?';

  @override
  String get onboardingStepReadyTitle => 'You\'re almost ready!';

  @override
  String get proficiencyNone => 'I don\'t know Santali';

  @override
  String get proficiencyUnderstandsSome => 'I understand some Santali';

  @override
  String get proficiencyFluentSpeaker => 'I speak Santali';

  @override
  String get proficiencyBeginnerReader => 'I can read a little Ol Chiki';

  @override
  String get proficiencyFluentReader => 'I already read Ol Chiki';

  @override
  String get goalSpeakSantali => 'Speak Santali';

  @override
  String get goalUnderstandSantali => 'Understand Santali';

  @override
  String get goalReadOlChiki => 'Read Ol Chiki';

  @override
  String get goalWriteOlChiki => 'Write Ol Chiki';

  @override
  String get goalLearnEverything => 'Learn everything';

  @override
  String get goalHelpMyChild => 'Help my child learn';

  @override
  String get goalPrepareExam => 'Prepare for school or an exam';

  @override
  String get audioModeTargetOnly => 'Santali only';

  @override
  String get audioModeBilingual => 'Santali, then my language';

  @override
  String get audioModeTranslationOnDemand =>
      'Play translation only when I tap it';

  @override
  String get dailyGoalLabel => 'Daily goal';

  @override
  String minutesPerDay(int minutes) {
    return '$minutes min/day';
  }

  @override
  String get downloadStarterAudio => 'Download starter audio';

  @override
  String get downloadStarterAudioSubtitle => 'Learn offline from day one';

  @override
  String get backButton => 'Back';

  @override
  String get joharLoading => 'Johar... Loading';

  @override
  String get somethingWentWrong => 'Something went wrong!';

  @override
  String get offlineMode => 'Offline mode. Showing cached content.';

  @override
  String get offlineProgressCached => 'Offline. Progress cached locally.';

  @override
  String get syncingProgress => 'Syncing progress...';

  @override
  String get progressSynced => 'Progress synced!';

  @override
  String get failedToSyncProgress => 'Failed to sync progress.';

  @override
  String get processing => 'Processing...';

  @override
  String get pleaseLogInToPurchase => 'Please log in to purchase courses.';

  @override
  String get creatingSecureOrder => 'Creating secure server order...';

  @override
  String get openingPaymentGateway => 'Opening payment gateway...';

  @override
  String get verifyingPayment => 'Verifying payment with server...';

  @override
  String get courseUnlocked => 'Course successfully unlocked!';

  @override
  String get failedToCreateOrder => 'Failed to create payment order';

  @override
  String get paymentVerificationFailed => 'Payment verification failed';

  @override
  String checkoutUnexpectedError(String error) {
    return 'Checkout encountered an unexpected error: $error';
  }

  @override
  String unlockCourse(String amount) {
    return 'Unlock Course (₹$amount)';
  }

  @override
  String get trustBadgeSecureCheckout =>
      '256-bit encrypted checkout via Razorpay • Instant access';

  @override
  String get webMonetizationRestrictedTitle => 'Monetization restricted on Web';

  @override
  String get webMonetizationNotice =>
      'Razorpay checkouts and App Store reviews are only supported on the Olitun Mobile Application. Please load this on Android/iOS to unlock.';

  @override
  String get aboutThisCourse => 'About this course';

  @override
  String get courseOutcome => 'Course Outcome';

  @override
  String get premiumCourseBadge => 'PREMIUM COURSE';

  @override
  String get maranJauharTitle => 'Maran Jauhar! 🎉';

  @override
  String get startLearning => 'Start Learning';

  @override
  String get paywallValueOfflineTitle => 'Full Offline Pack Access';

  @override
  String get paywallValueOfflineSubtitle =>
      'Download lessons, audio pronunciations, and quizzes for anytime offline learning.';

  @override
  String get paywallValueAiTitle => 'Unlimited AI Translations';

  @override
  String get paywallValueAiSubtitle =>
      'Instant Ol Chiki translations and pronunciation guides without query limits.';

  @override
  String get paywallValueAdFreeTitle => 'Zero Ad Interruptions';

  @override
  String get paywallValueAdFreeSubtitle =>
      'Experience 100% distraction-free language practice across all modules.';

  @override
  String get paywallValueLifetimeTitle => 'Lifetime Access Guarantee';

  @override
  String get paywallValueLifetimeSubtitle =>
      'Pay once with no recurring fees, subscriptions, or hidden charges.';

  @override
  String get navLearn => 'Learn';

  @override
  String get navBakhed => 'Bakhed';

  @override
  String get navProfile => 'Profile';

  @override
  String navTabSemantics(String label) {
    return '$label tab';
  }

  @override
  String navItemSemantics(String label) {
    return '$label navigation item';
  }

  @override
  String get kudosMistake1 =>
      'Mistakes reviewed. That\'s how mastery is built.';

  @override
  String get kudosMistake2 =>
      'Mastery in progress! You transformed mistakes into wisdom.';

  @override
  String get kudosMistake3 =>
      'Fantastic! Correcting mistakes is the secret to fluency.';

  @override
  String get kudosMistake4 =>
      'Brilliant review! You are learning faster by refining errors.';

  @override
  String get reviewToday => 'TODAY\'S REVIEW';

  @override
  String get reviewLoading => 'Loading your review…';

  @override
  String get reviewDueOne => '1 review due';

  @override
  String reviewDueOther(int count) {
    return '$count reviews due';
  }

  @override
  String reviewDueSubtitle(int minutes) {
    return '~$minutes min · from lessons you already started';
  }

  @override
  String get reviewStart => 'Start review';

  @override
  String get reviewCaughtUp => 'You\'re caught up.';

  @override
  String reviewCaughtUpRetained(int count) {
    return '$count items retained so far. Keep remembering.';
  }

  @override
  String get reviewCaughtUpEmpty =>
      'Start a lesson below — what you learn will show up here for review.';

  @override
  String get reviewContinueLearning => 'Continue learning';

  @override
  String get reviewLearnNew => 'Learn something new';

  @override
  String reviewRetained(int count) {
    return '$count retained';
  }

  @override
  String get reviewExit => 'Exit review';

  @override
  String reviewSessionTitle(int current, int total) {
    return 'Today\'s Review $current of $total';
  }

  @override
  String get reviewSessionTitleBare => 'Today\'s Review';

  @override
  String get reviewComplete => 'Review complete';

  @override
  String get reviewCorrectFeedback => 'Correct — nice recall.';

  @override
  String get reviewWrongFeedback => 'Not quite — this one comes back sooner.';

  @override
  String reviewCorrectAnswer(String answer) {
    return 'Correct answer: $answer';
  }

  @override
  String get reviewHintTyping => 'Type each sound, slowly.';

  @override
  String get reviewHintListening =>
      'Listen again — match the sound to the meaning.';

  @override
  String get reviewHintRecognition => 'Sound it out from the Ol Chiki letters.';

  @override
  String get reviewRepromptListen => 'LISTEN';

  @override
  String get reviewRepromptWrite => 'WRITE IN OL CHIKI';

  @override
  String get reviewRepromptMeaning => 'WHAT DOES THIS MEAN?';

  @override
  String get reviewPlayAudio => 'Play audio';

  @override
  String get reviewReplayAudio => 'Replay audio';

  @override
  String get reviewCheck => 'Check';

  @override
  String get reviewFinish => 'Finish review';

  @override
  String get reviewBackHome => 'Back to Home';

  @override
  String get reviewDone => 'Done';

  @override
  String get reviewCaughtUpShort =>
      'Nothing due. Learn something new to keep going.';

  @override
  String reviewSummaryScore(int correct, int total, int accuracy) {
    return '$correct of $total correct ($accuracy%)';
  }

  @override
  String reviewSummaryMastered(int mastered, int stars) {
    return '$mastered mastered · +$stars stars';
  }

  @override
  String get reviewSummaryRecovery =>
      'Missed items come back sooner — that is the system working, not failing.';

  @override
  String get reviewLoadError => 'Couldn\'t load your review';

  @override
  String reviewLoadErrorBody(int count) {
    return 'Your $count due reviews are safe — the lesson content just didn\'t load. Check your connection and retry.';
  }

  @override
  String get notifReviewTitleOne => '1 review ready';

  @override
  String notifReviewTitleOther(int count) {
    return '$count reviews ready';
  }

  @override
  String notifReviewBodyOne(int minutes) {
    return '1 item is ready for review (~$minutes min). Open Today\'s Review when you have a moment.';
  }

  @override
  String notifReviewBodyOther(int count, int minutes) {
    return '$count items are ready for review (~$minutes min). Open Today\'s Review when you have a moment.';
  }

  @override
  String get notifStruggleTitle => 'Tricky ones are back';

  @override
  String get notifStruggleBodyOne =>
      'A word you found tricky is due again — a quick retry locks it in.';

  @override
  String notifStruggleBodyOther(int count) {
    return '$count words you found tricky are due again — a quick retry locks them in.';
  }

  @override
  String get notifGentleTitle => 'Your Santali is waiting';

  @override
  String get notifGentleBody =>
      'A short review keeps what you learned fresh. No rush.';

  @override
  String get santaliAiVoice => 'Santali AI Voice';

  @override
  String get closeVoiceStudio => 'Close voice studio';

  @override
  String get createVoiceAction => 'CREATE VOICE';

  @override
  String get creatingVoiceProgress => 'CREATING VOICE...';

  @override
  String get voiceStatusWorking => 'Giving your words a Santali voice…';

  @override
  String get voiceStatusIdle => 'Type it. Hear it. Share it.';

  @override
  String voiceStatusPlaying(String voice) {
    return 'Playing • $voice';
  }

  @override
  String get voiceStatusReady => 'Ready • tap play';

  @override
  String get voiceStatusOpenPlayer => 'Voice ready • open player below';

  @override
  String get voiceCacheTip =>
      'Tip: repeat clips are instant and free — they replay from cache.';

  @override
  String get voiceDownloadFailed => 'Download failed.';

  @override
  String get voiceInputHint => 'ᱟᱢᱟᱜ ᱧᱩᱛᱩᱢ ᱫᱚ ᱪᱮᱫ ᱠᱟᱱᱟ? — type in Ol Chiki...';

  @override
  String get voicePlayerTab => 'PLAYER';

  @override
  String get voiceCreatingBack => 'Creating your voice…';

  @override
  String get voiceEmptyBack => 'Your voice will appear here';

  @override
  String get voiceEditText => 'Edit text';

  @override
  String get voiceDismiss => 'Dismiss';

  @override
  String get voicePlaybackSpeed => 'Playback speed';

  @override
  String get voiceSaving => 'SAVING…';

  @override
  String get voiceDownload => 'DOWNLOAD';

  @override
  String get voiceRegenerate => 'REGENERATE';

  @override
  String get voicePickerHeader => 'VOICE  •  ᱟᱲᱟᱝ';

  @override
  String get voiceStyleHeader => 'STYLE  •  ᱨᱚᱲ';

  @override
  String get voiceSignInUpper => 'SIGN IN';

  @override
  String get voiceRetryUpper => 'RETRY';

  @override
  String get aiStudioTitle => 'AI Studio';

  @override
  String get aiStudioToolTranscribe => 'Transcribe';

  @override
  String get aiStudioToolTranslate => 'Translate';

  @override
  String get aiStudioToolScan => 'Scan';

  @override
  String get aiStudioHeadline =>
      'From a page or a voice\nto words you can use.';

  @override
  String get aiStudioSubhead =>
      'Translate text, transcribe a short recording, or scan a document. Review the result before taking it anywhere.';

  @override
  String get aiStudioStep1 => '1  Add input';

  @override
  String get aiStudioStep2 => '2  Process with consent';

  @override
  String get aiStudioStep3 => '3  Review & use';

  @override
  String get aiStudioNotConfigured =>
      'AI processing is not available in this build. You can prepare text here or use the free script converter below.';

  @override
  String get aiStudioYourText => 'Your text';

  @override
  String get aiStudioYourAudio => 'Your audio';

  @override
  String get aiStudioYourDocument => 'Your document';

  @override
  String get aiStudioSourceLanguage => 'Source language';

  @override
  String get aiStudioTranslateNote =>
      'Translate into Santali (Ol Chiki). Up to 2,000 characters.';

  @override
  String get aiStudioTextToTranslate => 'Text to translate';

  @override
  String get aiStudioTextPlaceholder => 'Type or paste your text';

  @override
  String get aiStudioTextLimitError =>
      'Choose a passage of 2,000 characters or fewer.';

  @override
  String get aiStudioSpeakNote =>
      'Speak normally. Recording stops automatically at 30 seconds. You can also upload a WAV file instead.';

  @override
  String get aiStudioRecordVoice => 'Record voice';

  @override
  String aiStudioStopRecording(String seconds) {
    return 'Stop recording · ${seconds}s';
  }

  @override
  String get aiStudioListening =>
      'Listening… Tap Stop recording when you are done.';

  @override
  String get aiStudioOrExistingRecording => 'Or use an existing recording';

  @override
  String get aiStudioUploadWav => 'Upload WAV file';

  @override
  String get aiStudioReplaceRecording => 'Replace recording';

  @override
  String get aiStudioOpening => 'Opening…';

  @override
  String get aiStudioDocNote =>
      'PDF, PNG or JPG · up to 10 MB and 10 pages\nUse a clear, upright page with readable text.';

  @override
  String get aiStudioChooseFile => 'Choose file';

  @override
  String get aiStudioReplaceFile => 'Replace file';

  @override
  String get aiStudioCapturePage => 'Capture page';

  @override
  String get aiStudioProcessing => 'Processing… Keep this screen open.';

  @override
  String aiStudioProcessWithAi(String tool) {
    return '$tool with AI';
  }

  @override
  String get aiStudioReviewAndUse => 'Review & use';

  @override
  String get aiStudioResultPlaceholder => 'Your result will appear here.';

  @override
  String get aiStudioResultDisclaimer =>
      'Nothing has been published or shared. Once text is ready, you can correct it, copy it, or choose a passage for the next step.';

  @override
  String get aiStudioReviewHelper =>
      'Review AI text before copying or sharing.';

  @override
  String get aiStudioCopy => 'Copy';

  @override
  String get aiStudioShare => 'Share';

  @override
  String get aiStudioCopyToShare => 'Copy to share';

  @override
  String get aiStudioTranslateResult => 'Translate result';

  @override
  String get aiStudioSendToVoiceStudio => 'Voice Studio';

  @override
  String get aiStudioAuto => 'Auto';

  @override
  String get aiStudioLive => 'Live';

  @override
  String get aiStudioThinking => 'Thinking';

  @override
  String get aiStudioScanningLive =>
      'Reading your page — updates appear here live.';

  @override
  String get aiStudioLookingForConverter =>
      'Looking for the free script converter?';

  @override
  String get aiStudioDisclaimer =>
      'AI results can contain mistakes; review names, numbers and spelling before use.';

  @override
  String aiStudioPassageNote(int limit) {
    return 'Choose or edit a passage of up to $limit characters. Your original result will stay unchanged.';
  }

  @override
  String get aiStudioPassageToSend => 'Passage to send';

  @override
  String get aiStudioPassageLimitError =>
      'Shorten the passage to continue. Nothing is truncated.';

  @override
  String get aiStudioUploadPrompt => 'Upload document or capture page';

  @override
  String get aiStudioUploadFormats => 'PDF, PNG or JPG · up to 10 MB';

  @override
  String aiStudioJobId(String id) {
    return 'Job: $id';
  }

  @override
  String get aiStudioCheckStatus => 'Check status';

  @override
  String get aiStudioReplaceWithScan =>
      'Replace my edits with latest scan text';

  @override
  String get aiStudioEditSource => 'Edit source input';

  @override
  String get olitun => 'Olitun';

  @override
  String get welcomeTagline => 'Learn Ol Chiki Script';

  @override
  String errorLoadingContent(String error) {
    return 'Error loading content: $error';
  }

  @override
  String get startQuiz2 => 'Start Quiz';

  @override
  String get practiceTyping => 'Practice Typing';

  @override
  String mediaDuration(int seconds) {
    return 'Duration: ${seconds}s';
  }

  @override
  String get noLearningContent => 'No learning content available.';

  @override
  String errorLoadingDetails(String error) {
    return 'Error loading details: $error';
  }

  @override
  String get culturalNotesPreparing => 'Cultural notes are being prepared.';

  @override
  String culturalNoteSource(String source) {
    return 'Source: $source';
  }

  @override
  String get noVocabularyItems => 'No vocabulary items defined.';

  @override
  String get lyricsBeingAdded => 'Lyrics are being added.';

  @override
  String get bakhedLabel => 'BAKHED';

  @override
  String get wordLabel => 'word';

  @override
  String get cancelLower => 'cancel';

  @override
  String greetingDayPart(String part) {
    return 'ᱡᱚᱦᱟᱨ • $part';
  }

  @override
  String get homePickupSubtitle =>
      'Pick up where you left off — small steps, every day.';

  @override
  String get homeNewcomerSubtitle =>
      'Start with your first letters — small steps, every day.';

  @override
  String get aiTranslatorTitle => 'AI Translator';

  @override
  String get voiceSpeakWithConfidence => 'Speak With\nConfidence';

  @override
  String get aiStudioPromoBadge => 'NEW • AI STUDIO';

  @override
  String get learnMore => 'Learn more';

  @override
  String get instantTranslate => 'Instant Translate';

  @override
  String get aiBadge => 'AI';

  @override
  String get yourLearningPath => 'YOUR LEARNING PATH';

  @override
  String stepOfPath(int step, int total) {
    return 'Step $step of $total: ';
  }

  @override
  String get learningPathSubtitle =>
      'A guided path matched to your Santali level.';

  @override
  String get santaliOlChikiLabel => 'SANTALI (OL CHIKI)';

  @override
  String get magicTranslatePrivacyNote =>
      'Translations are processed securely, cached via privacy hashes, and never linked to your profile.';

  @override
  String get close => 'CLOSE';

  @override
  String get aiVoicePromoBadge => 'NEW • AI VOICE';

  @override
  String get aiVoiceTitle => 'AI Voice';

  @override
  String get tryNow => 'Try now';

  @override
  String get k15Styles => 'ᱟᱲᱟᱝ • 15 styles';

  @override
  String get backToLearningPaths => 'Back to learning paths';

  @override
  String get learningPathsHeader => 'LEARNING PATHS';

  @override
  String get chooseYourJourney => 'Choose Your Journey';

  @override
  String get morePaths => 'MORE PATHS';

  @override
  String get plusTenXp => '+10 XP';

  @override
  String get strokeOrderHint =>
      'Watch the stroke flow and then switch to Tracing mode to replicate it.';

  @override
  String traceAccuracy(String feedback, int percent) {
    return '$feedback  Accuracy: $percent%';
  }

  @override
  String get niceWork => 'Nice!';

  @override
  String youScoredOutOf(int score, int total) {
    return 'You scored $score out of $total';
  }

  @override
  String percentFormat(int percent) {
    return '$percent%';
  }

  @override
  String get backLabel => 'Back';

  @override
  String get quizKeyboardHint =>
      'Arrow keys to navigate  •  1-4 to select  •  Enter ↵ to submit';

  @override
  String scoreOnly(int score) {
    return '$score';
  }

  @override
  String get pressEnter => 'Enter ↵';

  @override
  String get readyToTestYourself => 'Ready to test yourself?';

  @override
  String get takeTheQuiz => 'TAKE THE QUIZ';

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get browseView => 'BROWSE VIEW';

  @override
  String get openDictionary => 'Open Dictionary';

  @override
  String get learnLabel => 'LEARN';

  @override
  String get doneLabel => 'DONE';

  @override
  String get lockedForNowTitle => 'HOLD ON • LOCKED FOR NOW';

  @override
  String completeBlockerFirst(String blocker) {
    return 'Complete “$blocker” first to crack it open.';
  }

  @override
  String get interactiveHtmlTitle => 'Interactive HTML Content';

  @override
  String get interactiveHtmlBody =>
      'This lesson contains an interactive HTML experience. Tap below to launch it.';

  @override
  String get openInteractiveContent => 'Open Interactive Content';

  @override
  String get recommendedLabel => 'RECOMMENDED';

  @override
  String get audioPlaybackHint => 'Press Space to play audio • ← → to navigate';

  @override
  String get finishReviewing => 'FINISH REVIEWING';

  @override
  String get takeQuizNow => 'Take Quiz Now';

  @override
  String stepOfTotal(int step, int total) {
    return 'STEP $step OF $total';
  }

  @override
  String get checkConnectionPeriod => 'Check your connection and try again.';

  @override
  String sentencePronunciation(String pronunciation) {
    return 'Pronunciation: $pronunciation';
  }

  @override
  String get santaliLearner => 'SANTALI LEARNER';

  @override
  String get streakTip => 'Finish 3 lessons to keep your streak alive.';

  @override
  String get continueLearningArrow => 'Continue learning →';

  @override
  String get olitun2 => 'Olitun';

  @override
  String get santaliOlChikiTag => 'SANTALI • OL CHIKI';

  @override
  String get menuLabel => 'MENU';

  @override
  String get olitunPwaVersion => 'Olitun PWA • v2.4';

  @override
  String onboardingCounter(String current, String total) {
    return '$current · $total';
  }

  @override
  String get goalsTitle => 'What are your learning goals?';

  @override
  String get goalsSubtitle =>
      'Select all that apply to personalize your learning experience.';

  @override
  String get requiredLabel => 'REQUIRED';

  @override
  String get stepOneOfFive => 'Step 1 of 5';

  @override
  String get languageSubtitle =>
      'Select your mother tongue. We will use this language to explain Ol Chiki letters, word meanings, and audio lessons.';

  @override
  String get prefsSaveFailed =>
      'Could not save your preferences. Please try again.';

  @override
  String get selectMotherTongueToast =>
      'Please select your mother tongue / teaching language to continue.';

  @override
  String get onboardingHeadline => 'Learn Ol Chiki,\none step at a time';

  @override
  String get familiarityTitle => 'How familiar are you with Ol Chiki?';

  @override
  String get familiaritySubtitle =>
      'We will tailor your learning path accordingly.';

  @override
  String get displayTitle => 'How do you want to see content?';

  @override
  String get displaySubtitle =>
      'Choose your preferred script display. You can change this anytime.';

  @override
  String get practiceGoalTitle => 'How much do you want to practice?';

  @override
  String get practiceGoalSubtitle =>
      'Setting a small daily goal helps build a continuous learning streak.';

  @override
  String get olitunWordmark => 'OLITUN';

  @override
  String get learnOlChiki => 'LEARN OL CHIKI';

  @override
  String get spaceKey => 'SPACE';

  @override
  String get practicedSuccessfully => 'Practiced Successfully';

  @override
  String get revealAndContinue => 'REVEAL & CONTINUE';

  @override
  String get systemDiagnosticsTitle => 'System Diagnostics & Health';

  @override
  String get systemDiagnosticsSubtitle =>
      'Anonymized runtime performance & diagnostic telemetry';

  @override
  String get diagnosticPayloadPreview => 'Diagnostic Payload Preview';

  @override
  String get diagnosticPayloadCopied =>
      'Diagnostic payload copied to clipboard!';

  @override
  String get diagnosticsTileSubtitle =>
      'View runtime health, memory state & anonymized telemetry';

  @override
  String get deleteAllDownloadsTitle => 'Delete all downloads?';

  @override
  String get deleteAllDownloadsBody =>
      'This removes every offline story audio clip from this device. Stories will stream again when you are back online.';

  @override
  String get editYourName => 'Edit Your Name';

  @override
  String get save => 'Save';

  @override
  String get indigenousLanguagesTitle => 'Indigenous Languages Platform';

  @override
  String get indigenousLanguagesSubtitle =>
      'Explore native scripts & tribal languages of eastern India';

  @override
  String packsComingSoon(String name) {
    return '$name content & audio packs are coming soon!';
  }

  @override
  String learningLanguageSetTo(String name, String script) {
    return 'Learning language set to $name ($script)';
  }

  @override
  String get audioPack => 'Audio Pack';

  @override
  String get offlineLessons => 'Offline Lessons';

  @override
  String lettersCount(int count) {
    return '$count letters';
  }

  @override
  String get demoLabel => 'DEMO';

  @override
  String masteryAccuracy(int percent) {
    return 'Accuracy: $percent%';
  }

  @override
  String get masteryProgression => 'Mastery Progression';

  @override
  String get nextMilestone => 'NEXT MILESTONE';

  @override
  String roadToLevel(String level) {
    return 'Road to $level';
  }

  @override
  String badgeUnlockHint(String name, String target) {
    return 'To unlock the $name badge: $target';
  }

  @override
  String get closestBadge => 'Closest Badge Achievement';

  @override
  String unlockBadge(String name) {
    return 'Unlock the $name Badge';
  }

  @override
  String get reminderFrequency => 'Reminder Frequency';

  @override
  String get reminderFrequencySubtitle =>
      'Choose how often you would like to be reminded to practice Ol Chiki.';

  @override
  String get dailySchedulePreview => 'Daily Schedule Preview';

  @override
  String get sendTestNotification => 'Send Test Notification';

  @override
  String get chooseYourAvatarLower => 'Choose your avatar';

  @override
  String get avatarAnimationsFailed => 'Could not load avatar animations.';

  @override
  String get tryAgainLower => 'Try again';

  @override
  String get avatarSaveFailed => 'Could not save avatar. Please try again.';

  @override
  String since(String date) {
    return 'Since $date';
  }

  @override
  String get overallProgress => 'Overall Progress';

  @override
  String get noBookingsFound => 'No bookings found';

  @override
  String get bookingsEmptyHint =>
      'Book verified reciters for your ceremonies under the Bakhed tab.';

  @override
  String get waitlistBookingsFailed => 'Failed to load waitlist bookings.';

  @override
  String get assessmentScore => 'Assessment Score';

  @override
  String get avgLabel => 'Avg';

  @override
  String get adPrivacyRegionNote =>
      'Ad privacy settings are not required for your region.';

  @override
  String get signOutConfirmBody =>
      'Are you sure you want to sign out of your account on this device?';

  @override
  String get learningLanguageScript => 'Learning Language & Script';

  @override
  String get mistakeReview => 'Mistake Review';

  @override
  String get allCaughtUp => 'All caught up!';

  @override
  String get noMistakesToReview =>
      'No mistakes need review. Your Santali roots are strong!';

  @override
  String get mistakesMastered => 'Mistakes Mastered!';

  @override
  String get moreQuizzes => 'MORE QUIZZES';

  @override
  String get challengeYourself => 'CHALLENGE YOURSELF';

  @override
  String get chooseAQuiz => 'Choose a Quiz';

  @override
  String get noQuizzesYet => 'No quizzes yet!';

  @override
  String get completeLessonsFirst => 'Complete some lessons first';

  @override
  String get quizUnavailable => 'Quiz unavailable';

  @override
  String get quizUnavailableDetail =>
      'Quiz unavailable — this lesson does not contain enough valid questions yet.';

  @override
  String get quizLoadFailed => 'Could not load the quiz.';

  @override
  String translation(String text) {
    return 'Translation: \"$text\"';
  }

  @override
  String get audioNotAvailable => 'Audio is not available for this question.';

  @override
  String get mistakeReviewBadge => 'MISTAKE REVIEW';

  @override
  String get takesTwoMin => 'Takes 2 min';

  @override
  String get mistakesQuote =>
      '“Mistakes are just lessons asking for a second chance.”';

  @override
  String get quizKeyboardHintAlt =>
      '↑ / ↓ Navigate  •  1-4 Choose  •  Enter ↵ Submit';

  @override
  String get watchAdBonusStars => 'Watch Ad for +50 Bonus Stars';

  @override
  String get shareAchievement => 'Share Achievement';

  @override
  String get bonusStarsEarned => 'Bonus 50 Stars Earned! ⭐';

  @override
  String get rewardedAdCooldown =>
      'Rewarded ad is cooling down. Try again later.';

  @override
  String get scoreLabel => 'Score';

  @override
  String get accuracyLabel => 'Accuracy';

  @override
  String get starsEarned => 'Stars Earned';

  @override
  String get maxCombo => 'Max Combo';

  @override
  String get reviewMistakes => 'Review Mistakes';

  @override
  String get reviewMistakesSubtitle =>
      'Review what you got incorrect to build your mastery! Laha se!';

  @override
  String get correctColon => 'Correct:';

  @override
  String get correctAnswerColon => 'Correct Answer:';

  @override
  String get insightGuidance => 'Insight & Guidance:';

  @override
  String get selectMissingWord => 'Select the missing word:';

  @override
  String questionsWithLevel(int count, String level) {
    return '$count questions • $level';
  }

  @override
  String get startQuiz => 'START QUIZ';

  @override
  String questionsCount(int count) {
    return '$count questions';
  }

  @override
  String get outOfHearts => 'Out of Hearts!';

  @override
  String outOfHeartsSummary(int score, int total, int stars) {
    return 'You answered $score/$total correctly and earned $stars stars so far. Keep practicing to build your strength!';
  }

  @override
  String get watchAdRefillHearts => 'Watch Ad to Refill Hearts (Free)';

  @override
  String get backToQuizzes => 'Back to Quizzes';

  @override
  String get heartsRefilled => 'Hearts Refilled! ❤️❤️❤️';

  @override
  String get rewardedAdCooldownReset =>
      'Rewarded ad is cooling down. Please try regular reset.';

  @override
  String currentOfTotal(int current, int total) {
    return '$current/$total';
  }

  @override
  String get rhymesEndNote =>
      'That\'s everything here — new Bakhed coming soon!';

  @override
  String get rhymesLoadFailed => 'Could not load the rhymes list.';

  @override
  String get bakhedPreparing => 'Bakhed are being prepared';

  @override
  String get bakhedPreparingSubtitle =>
      'New listening stories will appear here after publishing.';

  @override
  String failedToJoinWaitlist(String error) {
    return 'Failed to join waitlist: $error';
  }

  @override
  String get waitlistJoined => 'Waitlist Joined! 🎉';

  @override
  String get waitlistJoinedBody =>
      'Thank you for submitting your details. Our cultural coordination team will contact you shortly via phone/WhatsApp to match you with a certified Binti Guru.';

  @override
  String get great => 'Great';

  @override
  String get joinBintiGuruWaitlist => 'Join Binti Guru Waitlist';

  @override
  String get bintiGuruFormSubtitle =>
      'Tell us about your ceremony. We will search for available certified reciters.';

  @override
  String get submitWaitlistEntry => 'Submit Waitlist Entry';

  @override
  String get bookVerifiedBintiGuru => 'Book a Verified Binti Guru';

  @override
  String get bintiGuruLandingBody =>
      'Binti is the sacred act of Santali recitation. Whether for Karam, Sohrai, Baha, weddings, or naming ceremonies, connect with certified, premium Binti reciters who preserve our cultural heritage.';

  @override
  String get joinWaitlistNow => 'Join waitlist now';

  @override
  String get howItWorks => 'HOW IT WORKS';

  @override
  String get newBadge => 'NEW';

  @override
  String get ctrlEnterCreate => 'Ctrl+Enter ↵ to create';

  @override
  String charCount(int current, int max) {
    return '$current / $max';
  }

  @override
  String get svgLoadFailed => 'Failed to load SVG animation';

  @override
  String get signIn => 'Sign In';

  @override
  String get shareCardTagline => 'OLITUN • ᱚᱞ ᱪᱤᱠᱤ';

  @override
  String get shareCardFooter => 'Learn Santali (Ol Chiki) • olitun.app';

  @override
  String get shareTextCopied => 'Share text copied to clipboard! 📋';

  @override
  String tracingPracticeGlyph(String glyph) {
    return 'Tracing practice — $glyph';
  }

  @override
  String mastery(int current, int required) {
    return 'Mastery: $current/$required';
  }

  @override
  String get onboardingStepsBody =>
      'Start with letters, build words, practice with quizzes, and keep your Santali learning journey alive.';

  @override
  String practiceModeLabel(String mode) {
    return 'Practice • $mode';
  }

  @override
  String greatJobTakeQuiz(String title) {
    return 'Great job! Take \"$title\" now to test your knowledge.';
  }

  @override
  String wordsNeedPractice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words need practice',
      one: '$count word needs practice',
    );
    return '$_temp0';
  }

  @override
  String voiceClipMeta(String voice, String style, String instant) {
    return '$voice • $style$instant';
  }

  @override
  String get continueWithEmail => 'Continue with Email';

  @override
  String get exploreAsGuest => 'Explore as Guest';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get guestSessionFailed =>
      'Could not start a guest session. Please try again.';

  @override
  String get couldNotLoadLessons => 'Could not load lessons';

  @override
  String get shareMessageCopied => 'Share message copied to clipboard! 📋';

  @override
  String get shareMilestoneTitle => 'Share Your Milestone';

  @override
  String get shareMilestoneSubtitle =>
      'Inspire others to learn Santali & Ol Chiki';

  @override
  String get copyTextSummary => 'Copy Text Summary';

  @override
  String get traceGuidelines => 'Trace the character guidelines accurately';

  @override
  String get showExample => 'Show example';

  @override
  String get signOut => 'Sign Out';

  @override
  String get delete => 'Delete';

  @override
  String get finishLesson => 'Finish Lesson';

  @override
  String get couldNotOpenShareSheet => 'Could not open share sheet';

  @override
  String get couldNotClearDownloads => 'Could not clear downloads';

  @override
  String get progressLoadFailed =>
      'Your saved progress is still safe. Try refreshing this view.';

  @override
  String get couldNotLoadProgress => 'Could not load progress';

  @override
  String get couldNotLoadQuizzes => 'Could not load quizzes';

  @override
  String get contentLoadFailed =>
      'Content could not be loaded. Please try again.';

  @override
  String get copiedToClipboard => 'Copied to clipboard!';

  @override
  String coursePackPreviewNotice(String name, String scriptName) {
    return '$name ($scriptName) course packs are in preview. Foundational learning content is active.';
  }

  @override
  String get aiAssistantActive => 'AI ASSISTANT ACTIVE';

  @override
  String get paywallPaymentCancelled =>
      'Payment cancelled. You can try again anytime.';

  @override
  String get paywallPaymentFailed =>
      'Payment didn\'t go through. Please try again.';

  @override
  String get paywallNotConfigured =>
      'Purchases aren\'t available right now. Please try again later.';

  @override
  String get paywallVerificationPending =>
      'Payment received. We\'ll confirm your unlock shortly.';

  @override
  String get paywallAndroidOnly =>
      'Purchases are available in the Olitun Android app.';

  @override
  String get paywallLockedLessonMessage =>
      'This lesson is part of a paid course. Unlock the course to continue.';

  @override
  String get watchAdUnlockLesson => 'Watch a short ad to unlock now';

  @override
  String get lessonUnlockedByAd => 'Lesson unlocked! Enjoy.';

  @override
  String get dailyBonusTitle => 'Free bonus stars';

  @override
  String get dailyBonusBody => 'Watch a short ad and earn 50 stars.';

  @override
  String get watchAd => 'Watch ad';

  @override
  String get updateRequiredTitle => 'Update Olitun to continue';

  @override
  String get updateRequiredBody =>
      'This version can no longer sign in or sync. Install the latest update from Google Play to keep learning.';

  @override
  String get updateRequiredButton => 'Update on Google Play';

  @override
  String get updateAvailableBanner => 'A new version of Olitun is ready.';

  @override
  String get updateAvailableAction => 'Update';

  @override
  String todayStripStreak(int count) {
    return '$count-day streak';
  }

  @override
  String get todayStripStartStreak => 'Start a streak';

  @override
  String todayStripGoal(int minutes, int goal) {
    return '$minutes / $goal min';
  }

  @override
  String get todayStripGoalDone => 'Goal done';

  @override
  String todayStripReviewsDue(int count) {
    return '$count due';
  }

  @override
  String todayStripSemantics(int streak, int minutes, int goal, int due) {
    return 'Today: streak $streak days, $minutes of $goal minutes, $due reviews due';
  }

  @override
  String streakLostTitle(int count) {
    return 'Your $count-day streak reset';
  }

  @override
  String get streakLostBody =>
      'No guilt. A 5-minute practice today starts a new one.';

  @override
  String get streakLostCta => 'Start again';

  @override
  String get streakLostDismiss => 'Dismiss';

  @override
  String dailyGoalMetToast(int minutes) {
    return 'Daily goal met: $minutes min today. Johar!';
  }

  @override
  String get wordOfDayEyebrow => 'WORD OF THE DAY';

  @override
  String get wordOfDayPlay => 'Play pronunciation';

  @override
  String get wordOfDayPractice => 'Practice this word';

  @override
  String get dailyPracticeTitle => 'Daily practice';

  @override
  String get dailyPracticeBadge => 'DAILY PRACTICE';

  @override
  String get nbaTitleDailyPractice => 'Keep your Ol Chiki sharp';

  @override
  String get nbaSubDailyPractice =>
      'A 5-minute mix of review, mistakes and new words.';

  @override
  String get nbaCtaDailyPractice => 'Start daily practice';

  @override
  String get nbaSubAllDonePractice =>
      'You finished every lesson. Daily practice keeps it fresh, and Bakhed is waiting too.';

  @override
  String get dailyPracticeExit => 'Exit practice';

  @override
  String get dailyPracticeComplete => 'Practice complete';

  @override
  String dailyPracticeProgress(int current, int total) {
    return 'Daily practice $current of $total';
  }

  @override
  String get dailyPracticeFinish => 'Finish practice';

  @override
  String dailyPracticeSummaryStars(int stars, int minutes) {
    return '+$stars stars · $minutes min logged';
  }

  @override
  String get nextButton => 'Next';

  @override
  String get firstLetterMeet => 'Your first Ol Chiki letter';

  @override
  String get firstLetterTrace => 'Trace it with your finger';

  @override
  String get firstLetterQuestion => 'Which letter did you just learn?';

  @override
  String get firstLetterDone => 'You learned your first Ol Chiki letter!';

  @override
  String get traceHintStart => 'Tap the start point and trace the shape';

  @override
  String get traceHintCloserStart =>
      'Start closer to the glowing dot, then follow the path';

  @override
  String get traceHintStayClose => 'Stay closer to the guide line';

  @override
  String get traceHintKeepGoing =>
      'Good start. Keep tracing to finish the shape';

  @override
  String get traceHintAlmost => 'Nice control. Complete the last bit cleanly';

  @override
  String get traceHintDone => 'Great trace!';

  @override
  String get wallpaperTitle => 'Wallpaper';

  @override
  String get wallpaperInput => 'Name or greeting';

  @override
  String get wallpaperHint => 'Type in English. johar becomes ᱡᱚᱦᱟᱨ.';

  @override
  String get wallpaperPetals => 'Leaves';

  @override
  String get wallpaperStars => 'Night sky';

  @override
  String get wallpaperWaves => 'Water';

  @override
  String get wallpaperRays => 'Sun';

  @override
  String get wallpaperSet => 'Set as wallpaper';

  @override
  String get wallpaperShare => 'Save or share picture';

  @override
  String get wallpaperFullView => 'Show or hide the controls';

  @override
  String get wallpaperFromWord => 'Make a wallpaper of this word';

  @override
  String get wallpaperDone => 'Your wallpaper has changed.';

  @override
  String get wallpaperStillOnly =>
      'This phone has no moving wallpapers, so a still one was set.';

  @override
  String get wallpaperAndroidOnly =>
      'Moving wallpapers need the Olitun app on an Android phone. Here you get a still picture.';

  @override
  String get wallpaperFailed =>
      'The wallpaper could not be made. Please try again.';

  @override
  String wallpaperMessage(String url) {
    return 'Made with Olitun. Learn Ol Chiki free: $url';
  }
}
