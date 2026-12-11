import 'plot_model.dart';

abstract interface class PlotRepository {
  Stream<List<Plot>> watchPlots(String ownerId);

  Future<void> addPlot(Plot plot);

  Future<void> updatePlot(Plot plot);

  Future<void> deletePlot(String plotId);
}
