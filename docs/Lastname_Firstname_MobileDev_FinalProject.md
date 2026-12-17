# PC16 – Mobile Development: Final Project Documentation

## 1. Application Information

| Field | Details |
|---|---|
| Application Name/Title | Bambike Go – Intramuros |
| Student Name | [Lastname, Firstname – replace before submission] |
| Course and Section | PC16 – Mobile Development with Lab, [Section – replace before submission] |
| Assessment Milestone | Milestone 3 – Finals (Terminal Assessment 3) |
| Brief Description | Bambike Go shows bamboo bike availability for Intramuros, lets riders reserve a bike before walking to the station, and gives staff a separate workspace for fleet and rental updates. It includes account creation, sign-in, and photo-led location cards. |

## 2. Application Overview and Purpose

Bambike Go is a Flutter mobile application prototype for a Bambike rental station in Intramuros. Riders can browse recorded availability, reserve a bike, view their rides, and explore nearby historic stops. Station staff sign in through a separate role and can manage bike records and rental status.

The app stores its accounts and bike records locally on one device. It demonstrates the intended rider and staff workflows but does not synchronize with other phones or a station server. A shared backend, trusted staff account setup, and live inventory updates are needed before availability can be relied on for real trips. The sample bikes and rates are demonstration values.

### Target Users

- Primary: visitors and tourists planning to rent a Bambike in Intramuros.
- Secondary: station staff who manage bikes and record handoffs.

### Problem Addressed

Visitors may walk to the station only to find that all bikes have already been rented. The app presents bike status before the trip; this prototype's status is local sample data rather than a live station feed.

### Objectives

General objective: To develop a Flutter mobile app prototype that helps Intramuros visitors check Bambike availability and helps station staff track the rental fleet.

Specific objectives:

- To design a consistent, high-fidelity user interface before final submission in Figma. **The Figma file and shareable link still need to be created.**
- To implement rider account creation and sign-in, with separate rider and staff navigation.
- To implement create, read, update, and delete actions for bike records.
- To implement reserve, cancel, checkout, return, and maintenance status flows.
- To show location cards using the supplied Intramuros photographs.
- To persist demo accounts, the local fleet, and the activity history on the device.
- To apply Flutter widgets, state updates, validation, and a cohesive visual design.

## 3. Application Features and Functionalities

| Feature | What it does |
|---|---|
| Sign-in and account creation | Lets a rider or staff member create a local demo account and sign in with the selected role. A seeded staff demo account is available: `staff@gmail.com` / `Staff2026`. The prototype does not provide production authentication or server-side role protection. |
| Separate rider and staff UI | Riders see Discover, My rides, and Explore. Staff see Overview, Fleet, and Activity. The two sets of tabs are kept separate by the locally selected account role. |
| Availability dashboard | Shows bikes recorded as available, reserved, or out on a ride. A visible note identifies this as demo inventory stored on this device. |
| Search and filters | Searches bikes by name or ID and filters by availability or touring type. |
| Rider reservation | Reserves an available bike for the signed-in rider and allows that rider to cancel it. |
| My rides | Lists reservations and active rentals belonging to the signed-in rider. |
| Intramuros locations | Shows labeled photo cards for Fort Santiago, Plaza San Luis, Casa Manila, and Puerta Real. |
| Fleet management | Lets staff add, edit, and remove bikes, including name, type, and hourly rate. |
| Checkout, return, and maintenance | Records staff rental handoffs and removes bikes from availability when they need service. |
| Activity log | Lists recent reservations, fleet edits, checkouts, returns, and removals with timestamps. |
| Local data storage | Stores demo accounts, bike records, and recent activity on the current device using `shared_preferences`. |

## 4. UI/UX Design (High-Fidelity)

The implemented Flutter UI uses the supplied Bambike and Intramuros photos with a warm stone, bamboo, forest, and terracotta palette. The supplied `homepage photo.jpg` is used as the sign-in hero image. Headings and body text use the platform's serif font family. A Figma prototype has not yet been created or linked; create it before submission, and set access to “Anyone with the link can view.”

**Figma Design Link:** [Add public Figma design URL before submission]

### Design System

| Element | Details |
|---|---|
| Color Palette | Forest green `#345440`; bamboo amber `#C58A45`; terracotta `#A4563F`; limestone cream `#F5EFE4`; stone `#D1C1A7`; dark ink `#302A25`; muted text `#7A7066`. |
| Typography | Platform serif family for a heritage feel; larger bold headings, medium-weight labels, and compact metadata. |
| Icons and Components | Material icons; full-width photo cards; status badges; search field; filter chips; role selector; sign-in and account forms; confirmation dialogs; staff menu; bottom navigation. |
| Layout and Spacing | Single-column, phone-first layout with 18–24 px page padding, rounded cards, photo overlays, and a persistent three-tab navigation bar. |

### High-Fidelity Screens

#### 4.1 Sign-in and Account Creation (Figma)

[Insert final sign-in and account-creation Figma screens here after creating the file.]

Design notes: A full-width Bambike photo establishes the place and product. A contrasting warm form panel contains role selection, sign-in fields, and the create-account path.

#### 4.2 Rider Discover (Figma)

[Insert final Rider Discover Figma screen here after creating the file.]

Design notes: A station photo and availability counts appear before search and bike cards, letting riders make a quick decision before walking to the station.

#### 4.3 Staff Overview (Figma)

[Insert final Staff Overview Figma screen here after creating the file.]

Design notes: A photo-led staff header and status counts lead to the fleet manager. Staff see their role indicated in the top bar.

#### 4.4 Intramuros Explore (Figma)

[Insert final Explore Figma screen here after creating the file.]

Design notes: Location-specific photographs and short captions help riders identify familiar stops around the walled city.

### UX Considerations

- Ease of use: account type and role-specific navigation make the next step clear.
- Consistency: photos, serif typography, earth tones, rounded cards, and status labels recur across the app.
- Readability and accessibility: strong contrast over photos, readable form labels, and large primary controls.
- Feedback: reservation actions confirm, form errors are shown, and the local demo-data limit is visible to riders and staff.

## 5. Application Screenshots and Module Documentation

**Insert actual screenshots captured from the running Flutter app below. Do not use mockups.** The screenshots should show the current build on a phone or responsive emulator, with each screenshot legible and paired with its purpose and actions.

### 5.1 Sign-in / Create Account

[Insert actual screenshot of the running sign-in or account-creation page here.]

Description: Introduces Bambike Go, lets a person choose Rider or Staff, and provides sign-in or account creation.

What users can do here:

- Sign in to an existing local demo account.
- Create a rider or staff demo account with name, email, and password.
- Switch account type before signing in.

### 5.2 Rider Discover

[Insert actual screenshot of the running Rider Discover page here.]

Description: Shows demo availability, search and filters, bike details, rates, and reservation controls.

What users can do here:

- Check the number of bikes recorded as available on this device.
- Search and filter bikes.
- Reserve an available bike or cancel their own reservation.

### 5.3 My Rides

[Insert actual screenshot of the running My rides page here.]

Description: Lists the signed-in rider's own reservations and active rentals.

What users can do here:

- Review a reserved or rented bike.
- Cancel their own reservation.

### 5.4 Explore Intramuros

[Insert actual screenshot of the running Explore page here.]

Description: Shows the supplied labeled photos for Fort Santiago, Plaza San Luis, Casa Manila, and Puerta Real.

What users can do here:

- Browse photo cards for local historic stops.
- Read a short description of each location.

### 5.5 Staff Overview

[Insert actual screenshot of the running Staff Overview page here.]

Description: Summarizes the fleet status and links staff to fleet management.

What users can do here:

- Review available, reserved, and on-ride counts.
- Open the fleet manager.

### 5.6 Staff Fleet

[Insert actual screenshot of the running Fleet page here.]

Description: Gives staff a status-tagged list of every bike in the local fleet.

What users can do here:

- Add, edit, or remove a bike.
- Check a bike out, record a return, or manage maintenance status.

### 5.7 Staff Activity

[Insert actual screenshot of the running Activity page here.]

Description: Shows the recent local reservations and fleet changes with timestamps.

What users can do here:

- Review reservations, checkouts, returns, and fleet updates.
- Confirm that a recent staff action was recorded.

## 6. Application Navigation and Workflow

The app opens on a sign-in page. After authentication, riders and staff see separate Material bottom navigation items. Account and inventory data are local to the current device in this prototype.

1. Starting page: choose Rider or Staff, then sign in or create a local demo account.
2. Rider flow: Discover shows availability and bikes. Reserve an available bike, then review it under My rides. Open Explore to browse the labeled Intramuros stops.
3. Staff flow: Overview shows status counts. Fleet provides add, edit, remove, checkout, return, and maintenance actions.
4. Review and return: Activity shows recent updates. Use bottom navigation to move between pages; use the sign-out control in the top bar to return to sign-in.

## 7. Development Tools and Technologies

| Tool / Technology | Purpose |
|---|---|
| Flutter | Mobile UI framework and cross-platform app runtime. |
| Dart | Programming language. |
| Visual Studio Code | Code editor and Flutter development environment. |
| Chrome browser | Responsive Flutter web preview used during development. |
| Android Emulator / physical device | [Capture screenshots and verify Android behavior before submission; no emulator/device was available while preparing this draft.] |
| Git and GitHub | Version control and source code hosting; the public repository link still needs to be added. |
| `shared_preferences` | Local persistence for demo accounts, bike records, and activity history. |
| `crypto` | Creates a local password verifier for the class prototype; it is not production authentication. |
| Material UI / Material Icons | Interface components, serif theming, and iconography. |

## 8. GitHub Repository and Figma Design Information

| Field | Details |
|---|---|
| Repository Name | [Add repository name before submission] |
| Repository Link | [Add accessible GitHub URL before submission] |
| Description | Complete Flutter source for Bambike Go, including `lib/`, `pubspec.yaml`, Android and web runners, supplied image assets, and this documentation draft. |

### Figma Design

| Field | Details |
|---|---|
| Figma File Name | [Add Figma file name before submission] |
| Figma Link | [Add viewable Figma URL before submission] |
| Access | Set to “Anyone with the link can view” and verify the link opens in a private browser window. |

The project contains no passwords or API keys. Demo account information is stored locally; do not use real account passwords. Staff role selection is for demonstration only and is not secured by a server. The GitHub repository and Figma design are not published yet.

## 9. Conclusion

Bambike Go demonstrates a photo-led Flutter app for Intramuros bike availability, local rider reservations, and separate staff fleet management. While developing the prototype, I applied Flutter widgets, role-based navigation, state updates, input validation, local storage, and supplied image assets. One challenge was keeping availability counts and bike status consistent as reservations and staff actions occur; a shared local store updates the dashboard and activity history together. The documentation still needs student details, actual running-app screenshots, a public Figma link, and an accessible GitHub repository. A backend and trusted staff accounts are required for real cross-device availability.
