# Public benefit

This page is for funders, partners and reviewers. It says what Olitun is for
and measures it against the
[Digital Public Goods Standard](https://digitalpublicgoods.net/standard/),
including what is missing. Olitun has **not** been reviewed or listed by the
Digital Public Goods Alliance.

## Who it serves

People who speak Santali but cannot read its script, children who are learning
to read, and people who want to learn the language. Santali is spoken mainly in
Jharkhand, West Bengal, Odisha and Bihar, and in Bangladesh and Nepal.

## Sustainable Development Goals

| Goal | How Olitun contributes |
| --- | --- |
| 4.5 Equal access to education, including for indigenous peoples | Teaches reading in the learner's own language, offline and on low-cost phones |
| 4.6 Literacy | Takes a learner from the first letter to sentences |
| 11.4 Protect cultural heritage | Keeps the Ol Chiki script in daily use through fonts, a keyboard and lessons |

We have not yet measured learning results. The
[learner validation plan](LEARNER_VALIDATION_PACKAGE.md) is written and has not
been run.

## Digital Public Goods Standard: where we stand

| Indicator | Status | Notes |
| --- | --- | --- |
| 1. Relevance to the SDGs | Done | See above |
| 2. Open licence | Partly | Code: Apache-2.0. Fonts: SIL OFL 1.1. Lesson content: not open yet, see [LICENSING.md](../LICENSING.md) |
| 3. Clear ownership | Partly | Code: see [NOTICE](../NOTICE). Written agreements for the fonts, lessons and recordings are still to be made |
| 4. Platform independence | Partly | The app is built on open-source frameworks. It needs Cloudflare Workers, D1 and R2, and Appwrite, which is open source. The Worker and its database run locally with open-source tools. Moving the live service to another host has not been tried |
| 5. Documentation | Done | [README](../README.md), [DEVELOPMENT.md](DEVELOPMENT.md), [ARCHITECTURE.md](../ARCHITECTURE.md) |
| 6. Data can be taken out | Partly | Lessons are plain JSON in `assets/seed/`. There is no export button for a learner's own data |
| 7. Privacy and law | Partly | [PRIVACY.md](../PRIVACY.md) lists all data and how to delete it. It has had no outside legal review |
| 8. Standards and good practice | Done | Unicode text, [accessibility notes](ACCESSIBILITY.md), automated tests and security scans on every change |
| 9a. Data security | Done | [SECURITY.md](../SECURITY.md) |
| 9b. Harmful content | Partly | Only administrators can add lessons. A written moderation policy is missing |
| 9c. Protection from harassment | Partly | Learners cannot message each other. The app does not ask for age, and its ads are not yet set up for children |

## Money today

The Android app shows ads, and the code supports paid courses. Translation and
speech use paid outside services. Learning to read must stay possible without
paying.

## What must come next

1. Agree in writing with every font designer, writer and speaker who owns what.
2. Open the lesson content under a Creative Commons licence.
3. Decide with community elders how bakhed (ceremonial recitation) may be shared.
4. Run the learner validation with real beginners and publish the results.
5. Make the app safe for children by default, including ads.
