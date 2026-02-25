import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';

class SegundaPantalla extends StatelessWidget {
  const SegundaPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IMPORTANTE: No le pongas AppBar aquí,
      // porque ya se lo pusimos al NavegadorPrincipal
      body: Container(
        padding: const EdgeInsets.all(16.0),
        child: const Center(
          child: Text(
            "Contenido de la Segunda Pantalla",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

// CAMBIO: Ahora es StatefulWidget para que el calendario pueda "escribir" la fecha
class FormularioTecnico1 extends StatefulWidget {
  const FormularioTecnico1({super.key});

  @override
  State<FormularioTecnico1> createState() => _FormularioTecnicoState1();
}

class _FormularioTecnicoState1 extends State<FormularioTecnico1> {
  ScreenshotController screenshotController = ScreenshotController();
  // Variables para guardar las selecciones de la tabla de presiones
  final TextEditingController presionDisenoController = TextEditingController();
  final TextEditingController presionOperacionController =
      TextEditingController();
  final TextEditingController tempDisenoController = TextEditingController();
  final TextEditingController tempOperacionController = TextEditingController();
  // Agrega estos controladores en tu clase (State)
  final TextEditingController controllerTecnico = TextEditingController();
  final TextEditingController controllerFecha = TextEditingController();
  final TextEditingController controllerUbicacion = TextEditingController();
  final TextEditingController controllerCliente = TextEditingController();
  final TextEditingController controllerContacto = TextEditingController();
  // TABLA 1: DATOS DE EQUIPO
  final TextEditingController controllerOS = TextEditingController();
  final TextEditingController controllerNomEquip = TextEditingController();
  final TextEditingController controllerIdent = TextEditingController();
  final TextEditingController controllerUso = TextEditingController();
  final TextEditingController controllerFluidos = TextEditingController();
  final TextEditingController controllerMarca = TextEditingController();
  final TextEditingController controllerSerie = TextEditingController();
  final TextEditingController controllerTipo = TextEditingController();
  final TextEditingController controllerObservaciones = TextEditingController();
  // Controladores para la sección TUB-CHQ (Tubería)
  final TextEditingController presionDisenoTubController =
      TextEditingController();
  final TextEditingController presionOperacionTubController =
      TextEditingController();
  final TextEditingController tempDisenoTubController = TextEditingController();
  final TextEditingController tempOperacionTubController =
      TextEditingController();

  // Ejemplo de cómo organizar la información para las tablas estáticas
  final Map<String, String> datosTabla1 = {
    "Técnico": "Nombre del Técnico",
    "Fecha":
        "${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}",
    "Ubicación": "Planta Central",
  };

  final Map<String, String> datosTabla2 = {
    "Cliente": "Empresa S.A.",
    "ID Reporte": "SAF-2024-001",
    "Estado": "En proceso",
  };
  @override
  void initState() {
    super.initState();
    // Creamos un controlador para cada disposición
    observacionesControllers = List.generate(
      disposiciones.length,
      (index) => TextEditingController(),
    );
  }

  Future<void> _guardarFotosEnCarpeta() async {
    // En iOS no se pide MANAGE_EXTERNAL_STORAGE, pero en Android sí
    if (Platform.isAndroid) {
      var status = await Permission.manageExternalStorage.status;
      if (!status.isGranted) {
        await Permission.manageExternalStorage.request();
        // Si sigue sin permiso, abrir ajustes
        if (!(await Permission.manageExternalStorage.isGranted)) {
          openAppSettings();
          return;
        }
      }
    }

    try {
      // 1. Marca de tiempo
      DateTime ahora = DateTime.now();
      String timestamp =
          "${ahora.year}-${ahora.month.toString().padLeft(2, '0')}-${ahora.day.toString().padLeft(2, '0')}_"
          "${ahora.hour.toString().padLeft(2, '0')}-${ahora.minute.toString().padLeft(2, '0')}-${ahora.second.toString().padLeft(2, '0')}";

      // 2. Nombre de la carpeta
      String nombreEquipo = controllerNomEquip.text.trim().replaceAll(' ', '_');
      String nombreCarpetaFinal = nombreEquipo.isEmpty
          ? "Caldera_Sin_Nombre_$timestamp"
          : "${nombreEquipo}_$timestamp";

      // 3. --- RUTA INTELIGENTE ---
      String rutaBase;
      if (Platform.isAndroid) {
        // Ruta para que aparezca en el explorador de archivos de Android
        rutaBase = '/storage/emulated/0/Condiciones_Calderas/Fotos';
      } else {
        // Ruta para iPhone (Carpeta de documentos de la App)
        final directory = await getApplicationDocumentsDirectory();
        rutaBase = '${directory.path}/Fotos';
      }

      final String rutaFinal = '$rutaBase/$nombreCarpetaFinal';
      final carpetaFinal = Directory(rutaFinal);

      if (!(await carpetaFinal.exists())) {
        await carpetaFinal.create(recursive: true);
      }

      // 4. Copiar las fotos (Asegúrate de tener 31 en tu lista)
      int contador = 0;
      for (int i = 0; i < fotos.length; i++) {
        if (fotos[i] != null) {
          String nombreArchivo = "Foto_Caldera_${i + 1}_$timestamp.jpg";
          String destino = '${carpetaFinal.path}/$nombreArchivo';

          await fotos[i]!.copy(destino);
          contador++;
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Se guardaron $contador fotos en: $nombreCarpetaFinal"),
          backgroundColor: Colors.teal,
        ),
      );
    } catch (e) {
      print("Error al guardar fotos: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _guardarPdfEnCarpeta(File archivoPdf) async {
    // Manejo de permisos específico por plataforma
    if (Platform.isAndroid) {
      var status = await Permission.manageExternalStorage.status;
      if (!status.isGranted) {
        await Permission.manageExternalStorage.request();
        if (!(await Permission.manageExternalStorage.isGranted)) {
          openAppSettings();
          return;
        }
      }
    }

    try {
      String nombreEquipo = controllerNomEquip.text.trim().replaceAll(' ', '_');
      if (nombreEquipo.isEmpty) nombreEquipo = "Caldera_Sin_Nombre";

      // --- GENERAR MARCA DE TIEMPO ---
      DateTime ahora = DateTime.now();
      String fechaHora =
          "${ahora.year}-${ahora.month.toString().padLeft(2, '0')}-${ahora.day.toString().padLeft(2, '0')}_"
          "${ahora.hour.toString().padLeft(2, '0')}-${ahora.minute.toString().padLeft(2, '0')}-${ahora.second.toString().padLeft(2, '0')}";

      // --- RUTA INTELIGENTE SEGÚN DISPOSITIVO ---
      String rutaBase;
      if (Platform.isAndroid) {
        // Carpeta pública en la raíz de Android
        rutaBase = '/storage/emulated/0/Condiciones_Calderas/PDF';
      } else {
        // Carpeta de documentos privada en iPhone
        final directory = await getApplicationDocumentsDirectory();
        rutaBase = '${directory.path}/PDF';
      }

      final carpetaDestino = Directory(rutaBase);

      // Crear la carpeta si no existe
      if (!(await carpetaDestino.exists())) {
        await carpetaDestino.create(recursive: true);
      }

      // Definimos el nombre del archivo
      String nombreArchivo = "Reporte_Caldera_${nombreEquipo}_$fechaHora.pdf";
      String rutaFinal = '${carpetaDestino.path}/$nombreArchivo';

      // Guardamos (copiamos) el archivo generado a la ruta final
      await archivoPdf.copy(rutaFinal);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("PDF guardado: $nombreArchivo"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print("Error al guardar PDF: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error al guardar el archivo"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  // Esta línea ahora sí encontrará tu imagen

  final String rutaBase = '/storage/emulated/0/Condiciones_Recipientes/PDF';
  // CODIGO PARA DIBUJAR EL PDF
  Future<void> _generarPDFManual() async {
    final ByteData data = await rootBundle.load('assets/safeco.jpg');
    final Uint8List bytesLogo = data.buffer.asUint8List();
    final imagenLogo = pw.MemoryImage(bytesLogo);

    final pdf = pw.Document();
    FocusScope.of(context).unfocus();

    // 1. Cargar imágenes de la Tabla 3
    List<pw.MemoryImage?> imagenesPdf = [];
    for (var foto in fotos) {
      if (foto != null) {
        final bytes = await foto.readAsBytes();
        imagenesPdf.add(pw.MemoryImage(bytes));
      } else {
        imagenesPdf.add(null);
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(25),
        header: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            // 1. Añadimos un margen a la derecha para que el logo no toque el borde
            margin: const pw.EdgeInsets.only(top: 10, bottom: 30, right: 210),
            child: pw.SizedBox(
              height: 40, // Altura fija
              width: 150, // Espacio ancho para que quepa "Safeco"
              child: pw.Image(
                imagenLogo,
                // 2. ESTA ES LA CLAVE: obliga a que toda la imagen Safeco
                // se encoja hasta caber en el cuadro sin cortarse
                fit: pw.BoxFit.contain,
              ),
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // CABECERA ESTILO APP
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: const pw.BoxDecoration(color: PdfColors.white),
              width: double.infinity,
              child: pw.Text(
                "",
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            pw.SizedBox(height: 20),

            // --- SECCIÓN 1: DATOS EQUIPO ---
            buildTabla1Final(),

            pw.SizedBox(height: 20),

            buildTabla2Final(),

            pw.SizedBox(height: 30),

            // --- SECCIÓN 3: LISTA DE DISPOSICIONES ---
            _tituloSeccion("3. LISTA DE DISPOSICIONES (1-19)"),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.black, width: 0.8),
              columnWidths: {
                0: const pw.FixedColumnWidth(25), // ID
                1: const pw.FlexColumnWidth(3), // Texto y Obs
                2: const pw.FixedColumnWidth(60), // Resultado
                3: const pw.FixedColumnWidth(90), // Foto Grande
              },
              children: List.generate(disposiciones.length, (index) {
                return pw.TableRow(
                  verticalAlignment: pw.TableCellVerticalAlignment.middle,
                  children: [
                    // ID con fondo gris
                    pw.Container(
                      height: 90,
                      color: PdfColors.grey200,
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        "${index + 1}",
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    // Contenido Central
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            disposiciones[index],
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 5),
                          // Recuadro de observación idéntico a la app
                          pw.Container(
                            width: double.infinity,
                            padding: const pw.EdgeInsets.all(4),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.grey100,
                              borderRadius: pw.BorderRadius.circular(2),
                            ),
                            child: pw.Text(
                              observacionesControllers[index].text.isEmpty
                                  ? "SIN OBSERVACIONES"
                                  : observacionesControllers[index].text,
                              style: pw.TextStyle(
                                fontSize: 8,
                                color: PdfColors.blue800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Resultado
                    pw.Center(
                      child: pw.Text(
                        resultados[index],
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: _obtenerColor(resultados[index]),
                        ),
                      ),
                    ),
                    // FOTO GRANDE
                    pw.Container(
                      height: 90,
                      child: imagenesPdf[index] != null
                          ? pw.Image(imagenesPdf[index]!, fit: pw.BoxFit.cover)
                          : pw.Center(
                              child: pw.Text(
                                "SIN FOTO",
                                style: pw.TextStyle(
                                  fontSize: 7,
                                  color: PdfColors.grey,
                                ),
                              ),
                            ),
                    ),
                  ],
                );
              }),
            ),
          ];
        },
      ),
    );
    // ..--- ESTE ES EL CIERRE DEL pdf.addPage QUE YA TIENES

    // AQUÍ PEGAS EL CÓDIGO NUEVO:
    final pdfBytes = await pdf.save();
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/temp_reporte.pdf');
    await file.writeAsBytes(pdfBytes);

    // Llamas a tu función de guardado para que se vaya a Condiciones_Recipientes/PDF
    await _guardarPdfEnCarpeta(file);
  } // <--- ESTA ES LA LLAVE QUE CIERRA LA FUNCIÓN _generarPDFManual

  // --- TABLA 1: DATOS DE EQUIPO (DISEÑO FIJO) ---
  pw.Widget buildTabla1Final() {
    return pw.Column(
      children: [
        // Encabezado Negro Manual
        pw.Container(
          width: double.infinity,
          color: PdfColors.black,
          padding: const pw.EdgeInsets.all(5),
          child: pw.Center(
            child: pw.Text(
              "DATOS DE EQUIPO",
              style: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
        ),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
          columnWidths: {
            0: const pw.FixedColumnWidth(60), // Etiqueta 1
            1: const pw.FlexColumnWidth(), // Valor 1
            2: const pw.FixedColumnWidth(60), // Etiqueta 2
            3: const pw.FlexColumnWidth(), // Valor 2
          },
          children: [
            _filaDoblePdf(
              "OS:",
              controllerOS.text,
              "Fecha:",
              _fechaController.text,
            ),
            _filaDoblePdf(
              "Nom.Equip:",
              controllerNomEquip.text,
              "Ubicacion:",
              controllerUbicacion.text,
            ),
            _filaDoblePdf(
              "Ident.:",
              controllerIdent.text,
              "Uso:",
              controllerUso.text,
            ),
            _filaDoblePdf(
              "Fluidos:",
              controllerFluidos.text,
              "Marca:",
              controllerMarca.text,
            ),
            _filaDoblePdf(
              "Serie:",
              controllerSerie.text,
              "Tipo:",
              controllerTipo.text,
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget buildTabla2Final() {
    return pw.Column(
      children: [
        // TITULO NEGRO INDEPENDIENTE (Esto arregla el error visual)
        pw.Container(
          width: double.infinity, // Obliga a ocupar todo el ancho
          color: PdfColors.black,
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          child: pw.Center(
            child: pw.Text(
              "PRESIONES Y TEMPERATURA",
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ),
        // TABLA DE DATOS JUSTO ABAJO
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
          columnWidths: {
            0: const pw.FixedColumnWidth(55), // ENV-CPD / TUB-CHQ
            1: const pw.FixedColumnWidth(45), // PRES / TEMP
            2: const pw.FlexColumnWidth(1), // DISEÑO
            3: const pw.FlexColumnWidth(1), // OPERACION
          },
          children: [
            // Sub-encabezado Gris
            pw.TableRow(
              children: [
                pw.Container(height: 16, color: PdfColors.grey300),
                pw.Container(height: 16, color: PdfColors.grey300),
                pw.Container(
                  color: PdfColors.grey300,
                  child: pw.Center(
                    child: pw.Text(
                      "DISEÑO",
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                pw.Container(
                  color: PdfColors.grey300,
                  child: pw.Center(
                    child: pw.Text(
                      "OPERACION",
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Filas de Datos
            // Filas de Datos

            // ... (Sub-encabezado Gris se queda igual)

            // 1. FILA: ENV-CPD (PRESION)
            _filaFinal(
              "ENV-CPD",
              "PRES.",
              presionDisenoController.text,
              unidadP_Diseno1, // UNIDAD DISEÑO PRESION 1
              presionOperacionController.text,
              unidadP_Operacion1, // UNIDAD OPERACION PRESION 1
            ),

            // 2. FILA: ENV-CPD (TEMPERATURA)
            _filaFinal(
              "",
              "TEMP.",
              tempDisenoController.text,
              unidadT_Diseno1, // UNIDAD DISEÑO TEMP 1
              tempOperacionController.text,
              unidadT_Operacion1, // UNIDAD OPERACION TEMP 1
            ),

            // 3. FILA: TUB-CHQ (PRESION)
            _filaFinal(
              "TUB-CHQ",
              "PRES.",
              presionDisenoTubController.text,
              unidadP_Diseno2, // UNIDAD DISEÑO PRESION 2
              presionOperacionTubController.text,
              unidadP_Operacion2, // UNIDAD OPERACION PRESION 2
            ),

            // 4. FILA: TUB-CHQ (TEMPERATURA)
            _filaFinal(
              "",
              "TEMP.",
              tempDisenoTubController.text,
              unidadT_Diseno2, // UNIDAD DISEÑO TEMP 2
              tempOperacionTubController.text,
              unidadT_Operacion2, // UNIDAD OPERACION TEMP 2
            ),
          ],
        ),
      ],
    );
  }

  pw.TableRow _filaFinal(
    String c1,
    String c2,
    String v1,
    String u1,
    String v2,
    String u2,
  ) {
    return pw.TableRow(
      children: [
        pw.Container(
          height: 25,
          child: pw.Center(
            child: pw.Text(
              c1,
              style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ),
        pw.Container(
          height: 25,
          color: PdfColors.grey100,
          child: pw.Center(
            child: pw.Text(c2, style: pw.TextStyle(fontSize: 7)),
          ),
        ),
        _celdaConUnidad(v1, u1),
        _celdaConUnidad(v2, u2),
      ],
    );
  }

  // Función para generar cada fila de forma idéntica

  pw.Widget _celdaConUnidad(String valor, String unidad) {
    return pw.Container(
      height: 25,
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Center(
              child: pw.Text(valor, style: pw.TextStyle(fontSize: 8)),
            ),
          ),
          pw.Container(
            width: 25,
            height: 25,
            decoration: const pw.BoxDecoration(
              color: PdfColors.grey200,
              border: pw.Border(
                left: pw.BorderSide(color: PdfColors.black, width: 0.5),
              ),
            ),
            child: pw.Center(
              child: pw.Text(unidad, style: pw.TextStyle(fontSize: 6)),
            ),
          ),
        ],
      ),
    );
  }

  // --- FUNCIONES DE SOPORTE (ESTILO IDÉNTICO) ---
  pw.TableRow _filaDoblePdf(String l1, String v1, String l2, String v2) {
    return pw.TableRow(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.all(4),
          color: PdfColors.grey100,
          child: pw.Text(
            l1,
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(v1, style: const pw.TextStyle(fontSize: 8)),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.all(4),
          color: PdfColors.grey100,
          child: pw.Text(
            l2,
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(v2, style: const pw.TextStyle(fontSize: 8)),
        ),
      ],
    );
  }

  pw.Widget _tituloSeccion(String texto) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          texto,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
        ),
        pw.Divider(thickness: 1, color: PdfColors.black),
        pw.SizedBox(height: 5),
      ],
    );
  }

  PdfColor _obtenerColor(String res) {
    if (res == 'CUMPLE') return PdfColors.green;
    if (res == 'NO CUMPLE') return PdfColors.red;
    if (res == 'N/A') return PdfColors.orange;
    return PdfColors.black;
  }

  void _limpiarFormulario() {
    setState(() {
      // 1. Limpiar todos los controladores de texto (Tabla 1, 2 y Observaciones)
      List<TextEditingController> todosLosControllers = [
        controllerOS,
        _fechaController,
        controllerNomEquip,
        controllerUbicacion,
        controllerIdent,
        controllerUso,
        controllerFluidos,
        controllerMarca,
        controllerSerie,
        controllerTipo,
        presionDisenoController,
        presionOperacionController,
        tempDisenoController,
        tempOperacionController,
        presionDisenoTubController,
        presionOperacionTubController,
        tempDisenoTubController,
        tempOperacionTubController,
        ...observacionesControllers,
      ];

      for (var c in todosLosControllers) {
        c.clear();
      }

      // 2. LIMPIAR RESULTADOS (SI/NO/NA)
      // Usamos 'resultados' que es como la llamaste arriba
      for (int i = 0; i < resultados.length; i++) {
        resultados[i] = 'Seleccionar'; // Volvemos al estado inicial
      }

      // 3. LIMPIAR FOTOS
      for (int i = 0; i < fotos.length; i++) {
        fotos[i] = null;
      }

      // 4. Resetear Unidades (Opcional, pero recomendado)
      unidadP_Diseno1 = "PSI";
      unidadP_Operacion1 = "PSI";
      unidadT_Diseno1 = "°C";
      unidadT_Operacion1 = "°C";
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Formulario limpiado por completo")),
    );
  }

  String unidadPresionDiseno = 'PSI';
  String unidadPresionOperacion = 'PSI';
  String tempDiseno = '°C';
  String tempOperacion = '°C';
  // Las variables para guardar la unidad seleccionada
  String unidadP_Diseno = 'PSI';
  String unidadP_Operacion = 'PSI';
  String unidadT_Diseno = '°C';
  String unidadT_Operacion = '°C';

  // DISEÑO
  String unidadP_Diseno1 = 'PSI';
  String unidadT_Diseno1 = '°C';
  String unidadP_Diseno2 = 'PSI'; // Nueva variable para la segunda fila
  String unidadT_Diseno2 = '°C'; // Nueva variable para la segunda fila

  // OPERACIÓN
  String unidadP_Operacion1 = 'PSI';
  String unidadT_Operacion1 = '°C';
  String unidadP_Operacion2 = 'PSI'; // Nueva variable para la segunda fila
  String unidadT_Operacion2 = '°C'; // Nueva variable para la segunda fila
  // VARIABLES PARA EL CALENDARIO
  final TextEditingController _fechaController = TextEditingController();
  List<String> resultados = List.generate(31, (index) => 'Seleccionar');
  List<File?> fotos = List.generate(31, (index) => null);

  List<TextEditingController> observacionesControllers = [];

  final ImagePicker _picker = ImagePicker();
  final List<String> disposiciones = [
    "Tener marcado o pintado el número de serie o único de identificación, clave o número de TAG.",
    "Contar con protecciones físicas como barreras de contención o cercas perimetrales entre otras, en el caso de los que se encuentren en áreas o zonas en donde puedan estar expuestos a golpes de vehículos.",
    "Mantener su sistema de soporte o de cimentación en condiciones tales que no afecten su operación.",
    "Disponer del espacio requerido para la operación de los equipos y, en su caso, la realización de las maniobras de mantenimiento, pruebas de presión y/o exámenes no destructivos . Las dimensiones mínimas serán equivalentes a las del elemento que mas espacio requiera (tubos, tapas, mamparas, quemadores u otros componentes), y a las maniobras consideradas en el mantenimiento, pruebas de presión y/o exámenes no destructivos.",
    "Contar con elementos de protección física o aislamiento, para evitar riesgos en los trabajadores por contacto con temperaturas extremas.",
    "Identificar la tubería con base al código de colores (Color de Seguridad, Información complementaria y dirección del flujo).",
    "Estar conectados a tierra física, cuando se trate de equipos que contengan o manejen líquidos y/o gases inflamables.",
    "Mantener sus instrumentos de control en condiciones seguras de operación.",
    "Contar con elementos que dirijan el desahogo de sus fluidos a través de dispositivos de relevo de presión, acordes con el estado de los fluidos-gases, vapores o líquidos a lugares donde no dañen a trabajadores ni al centro de trabajo.",
    "Contar con medios de extinción de incendios, en los equipos que contengan o manejen líquidos o gases inflamables, o sustancias combustibles, conforme a lo establecido por la NOM-002-STPS-2010, o las que la sustituyan",
    "Estar sujetos a los programas de revisión y mantenimiento",
    "Disponer de las hojas de datos de seguridad de los fluidos contenidos en los equipos, con base en lo previsto en la NOM-018-STPS-2015.",
    "Mantener las condiciones originales de diseño de los sistemas de calentamiento, tales como quemador y/o combustible, en el caso de intercambiadores de calor, y generadores de vapor o calderas.",
    "Contar con dispositivos de relevo de presión o elementos que controlen que la presión de operación sea menor o igual a la presión máxima de trabajo.",
    "Tener calibrados sus dispositivos de seguridad de acuerdo con lo previsto por el numeral 14.1 de la presente Norma.",
    "Contar con instrumentos de medición de presión, y que el rango de medición se encuentre entre 1.5 y 4 veces la presión de operación, o en el segundo tercio de la escala de la carátula.",
    "Colocar válvulas de cierre entre el equipo y los dispositivos de relevo de presión, únicamente en los casos previstos en el Apéndice B, incisos B3 y B3.1, de la NOM-093-SCFI-1994, o las que la sustituyan.",
    "Mantener al menos uno de los dispositivos de relevo de presión en servicio, cuando exista una conexión de tres vías.",
    "Calibrar el primer dispositivo de relevo de presión (disco de ruptura) a un valor inferior del segundo o último dispositivo de relevo de presión, cuando se encuentren instalados en serie.",
    "Contar con los dispositivos de relevo de presión e instrumentos de control que registren los límites de operación segura;",
    "Contar con dispositivos de relevo de presión instalados en el cuerpo y no en conexiones remotas;",
    "Prohibir la colocación de válvulas de cierre entre el equipo y los dispositivos de relevo de presión;",
    "Contar con los elementos de seguridad para evitar que operen en condiciones críticas por combustión, presión y/o nivel de agua;",
    "Mantener los instrumentos de control en condiciones que garanticen una operación segura;",
    "Revisar y probar periódicamente su funcionamiento;",
    "Verificar que el sistema de arranque y control de combustión se encuentre en buen estado para realizar el barrido de gases, previo al arranque, paro normal o en caso de una falla;",
    "Verificar que en el sistema de arranque y control de combustión, en caso de falla por combustión, se bloquee automáticamente el suministro de combustible, se accione la alarma de falla por combustión, se evite un reencendido automático y se mantenga el monitoreo continuo de flama;",
    "Constatar el funcionamiento de elementos de seguridad de nivel de agua:\n1) Nivel mínimo según fabricante.\n2) Referencias visuales (parte baja = nivel mínimo).\n3) Protección mecánica adecuada.\n4) Purgas externas con desagüe seguro.",
    "Dispositivos de relevo de presión:\n1) Accesibles y sin obstáculos.\n2) P. Calibración  P. Máxima de trabajo.\n3) Área desfogue calculada  suma de áreas inst.\n4) Conexiones independientes de vapor.\n5) Cerca de caldera y SIN válvulas de cierre.\n6) Descarga fuera de zonas de tránsito/maniobras.\n7) Área tubo descarga  área dispositivo.\n8) Drenaje para evitar sedimentos.\n9) Codos a  60cm y soporte independiente.\n10) Silenciadores con salida amplia para evitar que la contrapresión entorpezca la operación o disminuya la capacidad de descarga;",
    '''Verificar de los sistemas de purgas, lo siguiente:
1) Que permanezcan limpios los accesorios y elementos de control/seguridad, con la finalidad de evitar acumulaciones de residuos o formación de sedimentos que obstaculicen su operación, y
2) Que la descarga de las purgas se dirija a fosas de purgas y/o sistemas que permitan la reducción y amortiguación de la presión de descarga y el enfriamiento de los fluidos''',

    "Prevenir la formación de incrustaciones, oxidación o corrosión progresiva por la formación de zonas térmicas críticas que debiliten materiales o uniones en el cuerpo del equipo.",
  ];
  @override
  void dispose() {
    presionDisenoController.dispose();
    presionOperacionController.dispose();
    tempDisenoController.dispose();
    tempOperacionController.dispose();
    super.dispose();
  }

  Future<void> _tomarFoto(int index) async {
    // Intenta abrir la cámara
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality:
          50, // Reducimos calidad al 50% para que la app no sea pesada
    );

    if (photo != null) {
      setState(() {
        fotos[index] = File(
          photo.path,
        ); // Guarda el archivo en la posición de la fila
      });
    }
  }

  Future<void> _seleccionarFecha(BuildContext context) async {
    // 1. Esta línea es clave: quita el foco de cualquier input y
    // cierra el teclado antes de abrir el calendario. Evita que la app se trabe.
    FocusScope.of(context).unfocus();

    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      // NO agregues 'locale' a menos que configures delegados en MaterialApp
    );

    if (picked != null) {
      setState(() {
        // Formato Día/Mes/Año
        _fechaController.text = "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  // ESTA ES LA QUE COMBINA TEXTO + UNIDAD
  Widget _celdaHibrida(
    TextEditingController controller,
    String unidad,
    List<String> opciones,
    Function(String?) alCambiarUnidad,
  ) {
    return Container(
      height: 35,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 0.5),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              controller: controller,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 7),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 7),
              ),
            ),
          ),
          Container(width: 0.5, color: Colors.black, height: 45),
          Container(
            width: 50,
            color: Colors.grey[100],
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: opciones.contains(unidad) ? unidad : opciones.first,
                isDense: true,
                isExpanded: true,
                iconSize: 0,
                alignment: Alignment.center,
                style: const TextStyle(fontSize: 8, color: Colors.black),
                onChanged: alCambiarUnidad,
                items: opciones.map((String s) {
                  return DropdownMenuItem<String>(
                    value: s,
                    child: Center(
                      child: Text(s, style: const TextStyle(fontSize: 8)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Envolvemos TODO el Scaffold con el Screenshot widget
    return Screenshot(
      controller:
          screenshotController, // <--- La "cámara" que declaraste arriba
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: const Color.fromARGB(
            255,
            255,
            255,
            255,
          ), // El color que ya tenías
          title: Image.asset(
            'assets/safeco.jpg', // Usa la misma ruta que en el PDF
            height: 40,
            fit: BoxFit.contain, // <--- SIN el "pw.", solo BoxFit
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDatosEquipoTable(), // Esta es tu Tabla 1
              const SizedBox(height: 25),
              _buildPresionesTable(), // Esta es tu Tabla 2
              const SizedBox(height: 25),

              const Text(
                "LISTA DE DISPOSICIONES (1-19)",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const Divider(color: Colors.black, thickness: 1.5),
              const SizedBox(height: 10),
              _buildListaDisposiciones(), // Esta es tu Tabla 3 con fotos
            ],
          ),
        ),
      ),
    );
  }

  // --- TABLA 1: AQUÍ ESTÁ EL CAMBIO DEL CALENDARIO ---
  Widget _buildDatosEquipoTable() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(color: Colors.black),
          child: const Center(
            child: Text(
              "DATOS DE EQUIPO",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        Table(
          border: TableBorder.all(color: Colors.black),
          columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(1)},
          children: [
            TableRow(
              children: [
                _celdaDatoEquipo("OS:", controllerOS),

                // CELDA DE FECHA MODIFICADA
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Container(
                        width: 70,
                        padding: const EdgeInsets.all(8.0),
                        decoration: const BoxDecoration(
                          color: Color(0xFFEEEEEE),
                          border: Border(
                            right: BorderSide(color: Colors.black, width: 0.5),
                          ),
                        ),
                        child: const Text(
                          "Fecha:",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: TextField(
                            controller: _fechaController,
                            readOnly: true, // Para que no salga el teclado
                            onTap: () => _seleccionarFecha(
                              context,
                            ), // Llama al calendario
                            style: const TextStyle(fontSize: 11),
                            decoration: const InputDecoration(
                              hintText: "Seleccionar...",
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            TableRow(
              children: [
                _celdaDatoEquipo("Nom.Equip: ", controllerNomEquip),
                _celdaDatoEquipo("Ubicacion:", controllerUbicacion),
              ],
            ),
            TableRow(
              children: [
                _celdaDatoEquipo("Ident.:", controllerIdent),
                _celdaDatoEquipo("Uso:", controllerUso),
              ],
            ),
            TableRow(
              children: [
                _celdaDatoEquipo("Fluidos:", controllerFluidos),
                _celdaDatoEquipo("Marca:", controllerMarca),
              ],
            ),
            TableRow(
              children: [
                _celdaDatoEquipo("Serie:", controllerSerie),
                _celdaDatoEquipo("Tipo:", controllerTipo),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPresionesTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(color: Colors.black),
          child: const Center(
            child: Text(
              "PRESIONES Y TEMPERATURA",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Container(
          decoration: BoxDecoration(border: Border.all(color: Colors.black)),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _celdaGrisHeader(""),
                      _seccionVertical("ENV-CPO"),
                      _seccionVertical("TUB-CHQ"),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _celdaGrisHeader(""),
                      _celdaBlancaEtiqueta("PRES."),
                      _celdaBlancaEtiqueta("TEMP."),
                      _celdaBlancaEtiqueta("PRES."),
                      _celdaBlancaEtiqueta("TEMP."),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      _celdaGrisHeader("DISEÑO"),
                      // Fila 1: ENV-CPO Presión
                      _celdaHibrida(
                        presionDisenoController,
                        unidadP_Diseno1,
                        ['PSI', 'BAR', 'kg/cm²', 'kPa'],
                        (val) => setState(() => unidadP_Diseno1 = val!),
                      ),
                      // Fila 2: ENV-CPO Temperatura
                      _celdaHibrida(
                        tempDisenoController,
                        unidadT_Diseno1,
                        ['°C', '°F', '°K'],
                        (val) => setState(() => unidadT_Diseno1 = val!),
                      ),

                      // Fila 3: TUB-CHQ Presión (USAMOS EL CONTROLADOR TUB)
                      _celdaHibrida(
                        presionDisenoTubController,
                        unidadP_Diseno2,
                        ['PSI', 'BAR', 'kg/cm²', 'kPa'],
                        (val) => setState(() => unidadP_Diseno2 = val!),
                      ),
                      // Fila 4: TUB-CHQ Temperatura (USAMOS EL CONTROLADOR TUB)
                      _celdaHibrida(
                        tempDisenoTubController,
                        unidadT_Diseno2,
                        ['°C', '°F', '°K'],
                        (val) => setState(() => unidadT_Diseno2 = val!),
                      ),
                    ],
                  ),
                ),

                // --- COLUMNA DE OPERACION ---
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      _celdaGrisHeader("OPERACION"),
                      // Fila 1: ENV-CPO Presión
                      _celdaHibrida(
                        presionOperacionController,
                        unidadP_Operacion1,
                        ['PSI', 'BAR', 'kg/cm²', 'kPa'],
                        (val) => setState(() => unidadP_Operacion1 = val!),
                      ),
                      // Fila 2: ENV-CPO Temperatura
                      _celdaHibrida(
                        tempOperacionController,
                        unidadT_Operacion1,
                        ['°C', '°F', '°K'],
                        (val) => setState(() => unidadT_Operacion1 = val!),
                      ),

                      // Fila 3: TUB-CHQ Presión (USAMOS EL CONTROLADOR TUB)
                      _celdaHibrida(
                        presionOperacionTubController,
                        unidadP_Operacion2,
                        ['PSI', 'BAR', 'kg/cm²', 'kPa'],
                        (val) => setState(() => unidadP_Operacion2 = val!),
                      ),
                      // Fila 4: TUB-CHQ Temperatura (USAMOS EL CONTROLADOR TUB)
                      _celdaHibrida(
                        tempOperacionTubController,
                        unidadT_Operacion2,
                        ['°C', '°F', '°K'],
                        (val) => setState(() => unidadT_Operacion2 = val!),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildListaDisposiciones() {
    return Column(
      children: [
        // 1. EL OPERADOR SPREAD (...) ES LA CLAVE
        ...List.generate(disposiciones.length, (index) {
          int numero = index + 1;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(border: Border.all(color: Colors.black)),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // CELDA NÚMERO
                  Container(
                    width: 25,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      border: const Border(
                        right: BorderSide(color: Colors.black),
                      ),
                    ),
                    child: Text(
                      "$numero",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),

                  // CELDA TEXTO + OBSERVACIONES
                  Expanded(
                    flex: 5,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        border: Border(right: BorderSide(color: Colors.black)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            disposiciones[index],
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                            softWrap: true,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: TextField(
                              controller:
                                  observacionesControllers[index], // <--- ESTA LÍNEA FALTA
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                hintText: "OBSERVACIONES",
                                hintStyle: TextStyle(
                                  color: Colors.blue.withOpacity(0.6),
                                  fontSize: 9,
                                ),
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // CELDA DROPDOWN (CON TUS COLORES ORIGINALES)
                  Container(
                    width: 65,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: Colors.black)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: resultados[index],
                        isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down, size: 14),
                        style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                        onChanged: (String? newValue) {
                          setState(() {
                            resultados[index] = newValue!;
                          });
                        },
                        items:
                            <String>[
                              'Seleccionar',
                              'CUMPLE',
                              'NO CUMPLE',
                              'N/A',
                            ].map<DropdownMenuItem<String>>((String value) {
                              // AQUÍ RECUPERAMOS TUS COLORES
                              Color colorTexto = value == 'CUMPLE'
                                  ? Colors.green
                                  : (value == 'NO CUMPLE'
                                        ? Colors.red
                                        : (value == 'N/A'
                                              ? Colors.orange
                                              : Colors.grey));
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Center(
                                  child: Text(
                                    value,
                                    style: TextStyle(color: colorTexto),
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                  ),

                  // CELDA FOTO
                  GestureDetector(
                    onTap: () => _tomarFoto(index),
                    child: Container(
                      width: 80,
                      color: const Color(0xFFF5F5F5),
                      child: fotos[index] == null
                          ? const Icon(
                              Icons.camera_alt,
                              color: Colors.grey,
                              size: 30,
                            )
                          : Image.file(fotos[index]!, fit: BoxFit.cover),
                    ),
                  ),
                ],
              ),
            ),
          );
        }), // Aquí termina el mapeo de la lista
        // 2. LOS BOTONES (Siguen siendo hijos de la Column)
        const SizedBox(height: 25),
        Padding(
          padding: const EdgeInsets.only(bottom: 30, left: 10, right: 10),
          child: Row(
            children: [
              _buildBtnAccion("LIMPIAR", Colors.red[400]!, Icons.delete),
              const SizedBox(width: 8),
              _buildBtnAccion("PDF", Colors.blue[700]!, Icons.picture_as_pdf),
              const SizedBox(width: 8),
              _buildBtnAccion(
                "GUARDAR FOTOS",
                Colors.green[600]!,
                Icons.check_circle,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBtnAccion(String texto, Color color, IconData icono) {
    return Expanded(
      child: ElevatedButton.icon(
        onPressed: () {
          if (texto == "LIMPIAR") {
            _limpiarFormulario();
          } else if (texto == "PDF") {
            _generarPDFManual(); // <--- AGREGAMOS ESTA LÍNEA
          } else if (texto == "GUARDAR FOTOS") {
            _guardarFotosEnCarpeta();
          }
        },
        icon: Icon(icono, size: 16, color: Colors.white),
        label: Text(
          texto,
          style: const TextStyle(fontSize: 10, color: Colors.white),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }

  Widget _celdaGrisHeader(String texto) => Container(
    height: 35,
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.grey[300],
      border: Border.all(color: Colors.black, width: 0.5),
    ),
    child: Center(
      child: Text(
        texto,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
      ),
    ),
  );

  Widget _seccionVertical(String texto) => Expanded(
    child: Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 0.5),
      ),
      child: Center(
        child: RotatedBox(
          quarterTurns: 3,
          child: Text(
            texto,
            style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    ),
  );

  Widget _celdaBlancaEtiqueta(String texto) => Container(
    height: 35,
    width: double.infinity,
    decoration: BoxDecoration(
      border: Border.all(color: Colors.black, width: 0.5),
    ),
    child: Center(child: Text(texto, style: const TextStyle(fontSize: 9))),
  );

  // ESTO REEMPLAZA LOS CAMPOS DE PRESIÓN EN TU TABLA

  Widget _celdaDatoEquipo(String etiqueta, TextEditingController controlador) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Container(
            width: 70,
            padding: const EdgeInsets.all(8.0),
            decoration: const BoxDecoration(
              color: Color(0xFFEEEEEE),
              border: Border(
                right: BorderSide(color: Colors.black, width: 0.5),
              ),
            ),
            child: Text(
              etiqueta,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: TextField(
                controller:
                    controlador, // <--- AQUÍ SE CONECTA LA APP CON EL PDF
                style: const TextStyle(fontSize: 11),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
