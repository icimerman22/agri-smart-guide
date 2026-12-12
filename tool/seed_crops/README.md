# Seeding the crop catalog

`seed.mjs` writes the crops from `crops.json` into the Firestore collection `crops`. The catalog is already loaded into the team's Firestore database; use this script to load it into another Firebase project or into the local emulator.

Requires [Node.js](https://nodejs.org/) 20+.

```bash
cd tool/seed_crops
npm install
```

- **Into Firestore**: download a service account key from *Firebase Console → Project settings → Service accounts*, save it in `tool/.secrets/` (this folder is git-ignored) and run:

  ```bash
  GOOGLE_APPLICATION_CREDENTIALS=../.secrets/<key-file>.json GCLOUD_PROJECT=<project-id> npm run seed
  ```

- **Into the Firestore emulator**:

  ```bash
  FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GCLOUD_PROJECT=demo-agri-smart-guide npm run seed
  ```

## Crop images

The crop images are in `hosting-assets/public/crop-images/` and are deployed with `firebase deploy --only hosting` from the `hosting-assets` folder. `crops.json` does not contain image links, so after seeding a new project add an `imageUrl` field with the hosted image URL to each crop document; crops without one are shown with a placeholder.
