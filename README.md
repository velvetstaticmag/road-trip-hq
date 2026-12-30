# Road Trip HQ

A private family road-trip planner. Static files (GitHub Pages) + Supabase (database, login, file storage).

## Setup (once)

### 1. Create the database
1. Make a free project at https://supabase.com.
2. Open **SQL Editor > New query**, paste all of `schema.sql`, click **Run**.

### 2. Connect the app
In Supabase, copy the **Project URL** and the **anon** (or **publishable**) key into `config.js`.
Never use the `service_role` / secret key.

### 3. Lock it to your family
1. **Authentication > Users > Add user**: create one login per adult, with "Auto Confirm User" ticked.
2. **Authentication > Sign In / Providers**: turn **off** "Allow new users to sign up".

Forgot a password? Reset it from the same Users screen.

### 4. Publish
Create a GitHub repo (for example `road-trip-hq`), upload these files, then
**Settings > Pages > Deploy from a branch > main / root**.
A public repo is fine: your trip data is in Supabase behind login, not in the files.

### 5. First run
Sign in. The first sign-in creates **Wyoming Family Road Trip 2027** with the 14 starter places.
On the dashboard click **Find them** to place map pins, then check each pin.
To share: the other person signs in once, then you go to **Settings > Family access** and add their email.
(If they see "No trips yet", that is expected until you add them.)

## Check it on your real setup
1. Edit the trip name, wait for **Saved ✓**, refresh. It should stay.
2. Sign out and in. Same data.
3. Sign in on your phone. Same data.
4. Add a place, add it to a day, edit an expense, refresh.
5. Upload a file to a reservation and open it.

## Services and keys
| Service | Used for | Key |
|---|---|---|
| Supabase | database, login, files | URL + anon key |
| OpenStreetMap tiles, Nominatim, Overpass | map and place search | none |
| OSRM demo server | driving distance and time | none |

The map services are free shared servers meant for light personal use. They can be slow or briefly unavailable;
the app then says so instead of showing made-up numbers.

## Good to know
- Supabase pauses free projects after about a week with no activity. Restore it from the Supabase dashboard. Download a **Full backup** now and then.
- Ratings and reviews are not shown inside the app (they would need a paid Google Places key and a Google map). Each place has a link to Google Maps.
- Prices and hours show only when you type them or OpenStreetMap has them. Confirm before you go.
- Drive times exclude traffic, road closures and stop time.
- The app needs a connection; it does not work offline. Print the itinerary (Itinerary > Print / PDF) for dead zones.
- "Export trip (data)" leaves out uploaded files. "Full backup with files" includes them. Importing always makes a new trip. Duplicating a trip does not copy uploads.
- Family roles: **owner** (everything, including sharing), **editor**, **viewer** (read only).
