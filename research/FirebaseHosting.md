## Table of Contents
* [Table of Contents](#table-of-contents)
* [Will We Ever Owe Money?](#will-we-ever-owe-money)
* [Hosting](#how-to-host-on-firebase)
* [Key Commands](#key-commands)

## Will We Ever Owe Money?
No, as long as we stick to the free plan

"If you are not on the Blaze plan, and you reach the 10 GB/month limit of no-cost data transfer, 
we offer a short grace period but then your sites will be disabled. 
Your sites will remain disabled until the start of the next month..."
[Source](https://firebase.google.com/docs/hosting/usage-quotas-pricing)

We are limited on our outgoing data, but we should only be hosting it on firebase if
we are testing collaboration or demoing.

## How to Host on Firebase
download nodejs (LTS version). It should include npm https://nodejs.org
download firebase cli: https://firebase.google.com/docs/cli#windows-standalone-binary
[Source](https://firebase.google.com/docs/hosting/quickstart#install-cli)

### In Your Terminal
Please read everything before executing any commands

<pre> ```shell path\to\digital_whiteboard_sample> flutter build web --release ``` </pre>
- In order to host the app on firebase (or locally), we need our flutter web build
- Use the release version to see the end user's perspective

<pre> ```shell path\to\digital_whiteboard_sample> firebase init emulators ``` </pre>
- You should not have to do this, since it will already be set up in firebase.json
- Select Authentication, Firestore, and Hosting.
- Use default ports unless there is a conflict

<pre> ```shell path\to\digital_whiteboard_sample> firebase init hosting ``` </pre>
- This should also already be set up in firebase.json
- set **build/web** as public directory
- configure as single-page app
- do not do the github thing
- do not overwrite index.html

<pre> ```shell path\to\digital_whiteboard_sample> firebase emulators:start ``` </pre>
- This will locally host the web app, emulating what it what be like without deploying
- You might get scary warnings, ignore them
- To view the web app, use the IP address under Host:Port for Hosting.
- Should be 127.0.0.1:5000
- Type the ip address into your browser --> there it is
- It's still locally hosted, but you don't have to build it every time

<pre> ```shell path\to\digital_whiteboard_sample> firebase deploy --only hosting ``` </pre>
- This Uploads the build to live Firebase hosting
- should be able to access it via https://callisto-whiteboard.web.app

<pre> ```shell path\to\digital_whiteboard_sample> firebase hosting:disable ``` </pre>
- This stops serving the app. It will be cached in your browser, 
so if you close and reopen the tab the site will probably still be there

## Key Commands
flutter build web --release 
firebase init emulators
firebase init hosting
firebase emulators:start
firebase deploy --only hosting
firebase hosting:disable