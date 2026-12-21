import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'app/app.dart';
import 'app/app_dependencies.dart';
import 'app/firebase_error_app.dart';
import 'app/firebase_setup.dart';
import 'app/routes.dart';
import 'features/auth/data/firebase_auth_service.dart';
import 'features/crops/data/firestore_crop_data_source.dart';
import 'features/harvest/data/firestore_harvest_repository.dart';
import 'features/notes/data/firestore_note_repository.dart';
import 'features/plantings/data/firestore_planting_repository.dart';
import 'features/plots/data/firestore_plot_repository.dart';
import 'features/profile/data/firestore_profile_repository.dart';
import 'features/soil/data/firestore_soil_repository.dart';
import 'features/tasks/data/realtime_task_repository.dart';
import 'features/weather/data/open_meteo_weather_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final firebaseAuth = await initializeFirebase();
    final firestore = FirebaseFirestore.instanceFor(app: firebaseAuth.app);
    final dependencies = AppDependencies(
      authService: FirebaseAuthService(auth: firebaseAuth),
      profileRepository: FirestoreProfileRepository(firestore: firestore),
      taskRepository: RealtimeTaskRepository(
        FirebaseDatabase.instanceFor(app: firebaseAuth.app),
      ),
      noteRepository: FirestoreNoteRepository(firestore: firestore),
      plotRepository: FirestorePlotRepository(firestore: firestore),
      soilRepository: FirestoreSoilRepository(firestore: firestore),
      plantingRepository: FirestorePlantingRepository(firestore: firestore),
      cropDataSource: FirestoreCropDataSource(firestore: firestore),
      weatherRepository: OpenMeteoWeatherRepository(),
      harvestRepository: FirestoreHarvestRepository(),
    );
    final initialRoute = dependencies.authService.currentUser != null
        ? AppRoutes.home
        : AppRoutes.login;

    runApp(
      AgriSmartGuideApp(initialRoute: initialRoute, dependencies: dependencies),
    );
  } on FirebaseException catch (e) {
    debugPrint('Firebase initialization error: ${e.code} - ${e.message}');

    runApp(const FirebaseErrorApp());
  } catch (e, stackTrace) {
    debugPrint('Neočekivana pogreška inicijalizacije: $e');

    if (kDebugMode) {
      debugPrintStack(stackTrace: stackTrace);
    }

    runApp(const FirebaseErrorApp());
  }
}
