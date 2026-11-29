import Foundation

enum Fixture {
    static let stationList = Data(
        """
        [
          {"longitud":-6.18,"latitud":43.75,"id":2242,"estado":0,"redId":2,
           "red":{"id":2,"locale":"en","nombre":"Red exterior","descripcion":"REDEXT","tipoRed":"REDEXT"},
           "nombre":"Cabo de Peñas Buoy","altitudProfundidad":615.0,"disponible":true},
          {"longitud":-8.8935,"latitud":41.99,"id":2248,"estado":2,"redId":2,
           "red":{"id":2,"locale":"en","nombre":"Red exterior","descripcion":"REDEXT","tipoRed":"REDEXT"},
           "nombre":"Cabo Silleiro Buoy","altitudProfundidad":600.0,"disponible":false},
          {"longitud":-1.8889000415802002,"latitud":43.362850189208984,"id":1101,"estado":0,"redId":1,
           "red":{"id":1,"locale":"en","nombre":"Red costera","descripcion":"REDCOS","tipoRed":"REDCOS"},
           "nombre":"Pasaia II Buoy","altitudProfundidad":33.5,"disponible":true},
          {"longitud":-7.5,"latitud":43.1,"id":4001,"estado":0,"redId":9,
           "red":{"id":9,"locale":"en","nombre":"Other","descripcion":"OTHER","tipoRed":null},
           "nombre":"Unnetworked Buoy","altitudProfundidad":null,"disponible":true},
          {"longitud":-2.9,"latitud":43.6,"id":2136,"estado":0,"redId":2,
           "red":{"id":2,"locale":"en","nombre":"Red exterior","descripcion":"REDEXT","tipoRed":"REDEXT"},
           "nombre":"Bilbao-Vizcaya Buoy","altitudProfundidad":null,"disponible":true}
        ]
        """.utf8)

    static let stationListWithoutName = Data(
        """
        [{"longitud":-6.18,"latitud":43.75,"id":2242,
          "red":{"tipoRed":"REDEXT"},"altitudProfundidad":615.0,"disponible":true}]
        """.utf8)

    static let reading = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"id":34,"nombreParametro":"Peak Period","nombreColumna":"tp","paramEseoo":"Tp","valor":"1328","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":13,"nombreParametro":"Significant Wave Height","nombreColumna":"hm0","paramEseoo":"Hm0","valor":"340","factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":21,"nombreParametro":"Waves Peak coming-from direction","nombreColumna":"dmd_p","paramEseoo":"MeanDirPeak","valor":"315","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":20,"nombreParametro":"Waves Mean coming-from direction","nombreColumna":"dmd","paramEseoo":"MeanDir","valor":"311","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":32,"nombreParametro":"Mean Period Tm02","nombreColumna":"tm02","paramEseoo":"Tm02","valor":"1125","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":17,"nombreParametro":"Maximum Waves Height","nombreColumna":"hmax","paramEseoo":"Hmax","valor":null,"factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":15,"nombreParametro":"Wind Speed","nombreColumna":"vv_md","paramEseoo":"WindSpeed","valor":"445","factor":100.0,"unidad":"m/s","paramQC":false,"variable":"WIND","averia":false},
          {"id":16,"nombreParametro":"Wind coming-from Direction","nombreColumna":"dv_md","paramEseoo":"WindDir","valor":"250","factor":1.0,"unidad":"º","paramQC":false,"variable":"WIND","averia":false},
          {"id":99,"nombreParametro":"Latitude","nombreColumna":"lat","paramEseoo":"lat","valor":"43.75244","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false}
        ]}
        """.utf8)

    static let readingWithoutWindColumns = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"id":34,"nombreParametro":"Peak Period","nombreColumna":"tp","paramEseoo":"Tp","valor":"1328","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":13,"nombreParametro":"Significant Wave Height","nombreColumna":"hm0","paramEseoo":"Hm0","valor":"340","factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":21,"nombreParametro":"Waves Peak coming-from direction","nombreColumna":"dmd_p","paramEseoo":"MeanDirPeak","valor":"315","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":20,"nombreParametro":"Waves Mean coming-from direction","nombreColumna":"dmd","paramEseoo":"MeanDir","valor":"311","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":32,"nombreParametro":"Mean Period Tm02","nombreColumna":"tm02","paramEseoo":"Tm02","valor":"1125","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":17,"nombreParametro":"Maximum Waves Height","nombreColumna":"hmax","paramEseoo":"Hmax","valor":null,"factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":99,"nombreParametro":"Latitude","nombreColumna":"lat","paramEseoo":"lat","valor":"43.75244","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false}
        ]}
        """.utf8)

    static let readingWithOnlyWindSpeed = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"id":34,"nombreParametro":"Peak Period","nombreColumna":"tp","paramEseoo":"Tp","valor":"1328","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":13,"nombreParametro":"Significant Wave Height","nombreColumna":"hm0","paramEseoo":"Hm0","valor":"340","factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":21,"nombreParametro":"Waves Peak coming-from direction","nombreColumna":"dmd_p","paramEseoo":"MeanDirPeak","valor":"315","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":20,"nombreParametro":"Waves Mean coming-from direction","nombreColumna":"dmd","paramEseoo":"MeanDir","valor":"311","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":32,"nombreParametro":"Mean Period Tm02","nombreColumna":"tm02","paramEseoo":"Tm02","valor":"1125","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":17,"nombreParametro":"Maximum Waves Height","nombreColumna":"hmax","paramEseoo":"Hmax","valor":null,"factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"nombreColumna":"vv_md","valor":"445","factor":100.0,"variable":"WIND"},
          {"id":99,"nombreParametro":"Latitude","nombreColumna":"lat","paramEseoo":"lat","valor":"43.75244","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false}
        ]}
        """.utf8)

    static let readingWithCalmWind = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"id":34,"nombreParametro":"Peak Period","nombreColumna":"tp","paramEseoo":"Tp","valor":"1328","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":13,"nombreParametro":"Significant Wave Height","nombreColumna":"hm0","paramEseoo":"Hm0","valor":"340","factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":21,"nombreParametro":"Waves Peak coming-from direction","nombreColumna":"dmd_p","paramEseoo":"MeanDirPeak","valor":"315","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":20,"nombreParametro":"Waves Mean coming-from direction","nombreColumna":"dmd","paramEseoo":"MeanDir","valor":"311","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":32,"nombreParametro":"Mean Period Tm02","nombreColumna":"tm02","paramEseoo":"Tm02","valor":"1125","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":17,"nombreParametro":"Maximum Waves Height","nombreColumna":"hmax","paramEseoo":"Hmax","valor":null,"factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"nombreColumna":"vv_md","valor":"0","factor":100.0,"variable":"WIND"},
          {"nombreColumna":"dv_md","valor":"349","factor":1.0,"variable":"WIND"},
          {"id":99,"nombreParametro":"Latitude","nombreColumna":"lat","paramEseoo":"lat","valor":"43.75244","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false}
        ]}
        """.utf8)

    static let readingWithUnmeasuredWind = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"id":34,"nombreParametro":"Peak Period","nombreColumna":"tp","paramEseoo":"Tp","valor":"1328","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":13,"nombreParametro":"Significant Wave Height","nombreColumna":"hm0","paramEseoo":"Hm0","valor":"340","factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":21,"nombreParametro":"Waves Peak coming-from direction","nombreColumna":"dmd_p","paramEseoo":"MeanDirPeak","valor":"315","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":20,"nombreParametro":"Waves Mean coming-from direction","nombreColumna":"dmd","paramEseoo":"MeanDir","valor":"311","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":32,"nombreParametro":"Mean Period Tm02","nombreColumna":"tm02","paramEseoo":"Tm02","valor":"1125","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":17,"nombreParametro":"Maximum Waves Height","nombreColumna":"hmax","paramEseoo":"Hmax","valor":null,"factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"nombreColumna":"vv_md","valor":null,"factor":100.0,"variable":"WIND"},
          {"nombreColumna":"dv_md","valor":null,"factor":1.0,"variable":"WIND"},
          {"id":99,"nombreParametro":"Latitude","nombreColumna":"lat","paramEseoo":"lat","valor":"43.75244","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false}
        ]}
        """.utf8)

    static let readingWithUnreadableWind = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"id":34,"nombreParametro":"Peak Period","nombreColumna":"tp","paramEseoo":"Tp","valor":"1328","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":13,"nombreParametro":"Significant Wave Height","nombreColumna":"hm0","paramEseoo":"Hm0","valor":"340","factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"id":21,"nombreParametro":"Waves Peak coming-from direction","nombreColumna":"dmd_p","paramEseoo":"MeanDirPeak","valor":"315","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":20,"nombreParametro":"Waves Mean coming-from direction","nombreColumna":"dmd","paramEseoo":"MeanDir","valor":"311","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false},
          {"id":32,"nombreParametro":"Mean Period Tm02","nombreColumna":"tm02","paramEseoo":"Tm02","valor":"1125","factor":100.0,"unidad":"s","paramQC":false,"variable":"WAVE","averia":false},
          {"id":17,"nombreParametro":"Maximum Waves Height","nombreColumna":"hmax","paramEseoo":"Hmax","valor":null,"factor":100.0,"unidad":"m","paramQC":false,"variable":"WAVE","averia":false},
          {"nombreColumna":"vv_md","valor":"n/a","factor":100.0,"variable":"WIND"},
          {"nombreColumna":"dv_md","valor":null,"factor":1.0,"variable":"WIND"},
          {"id":99,"nombreParametro":"Latitude","nombreColumna":"lat","paramEseoo":"lat","valor":"43.75244","factor":1.0,"unidad":"º","paramQC":false,"variable":"WAVE","averia":false}
        ]}
        """.utf8)

    static let readingWithoutMaximumHeightColumn = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"nombreColumna":"tp","valor":"352","factor":100.0},
          {"nombreColumna":"hm0","valor":"70","factor":100.0},
          {"nombreColumna":"dmd","valor":"119","factor":1.0},
          {"nombreColumna":"tm02","valor":"406","factor":100.0}
        ]}
        """.utf8)

    static let readingWithoutValues = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"nombreColumna":"tp","valor":null,"factor":100.0},
          {"nombreColumna":"hm0","valor":null,"factor":100.0},
          {"nombreColumna":"dmd","valor":null,"factor":1.0},
          {"nombreColumna":"hmax","valor":null,"factor":100.0}
        ]}
        """.utf8)

    static let readingWithoutPeakPeriod = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"nombreColumna":"hm0","valor":"340","factor":100.0},
          {"nombreColumna":"dmd","valor":"311","factor":1.0},
          {"nombreColumna":"hmax","valor":null,"factor":100.0}
        ]}
        """.utf8)

    static let readingWithTextValue = Data(
        """
        {"fecha":"2026-11-28 14:00:00.0","datos":[
          {"nombreColumna":"tp","valor":"n/a","factor":100.0},
          {"nombreColumna":"hm0","valor":"340","factor":100.0},
          {"nombreColumna":"dmd","valor":"311","factor":1.0},
          {"nombreColumna":"hmax","valor":null,"factor":100.0}
        ]}
        """.utf8)

    static let readingWithUnreadableTime = Data(
        """
        {"fecha":"yesterday","datos":[
          {"nombreColumna":"tp","valor":"1328","factor":100.0},
          {"nombreColumna":"hm0","valor":"340","factor":100.0},
          {"nombreColumna":"dmd","valor":"311","factor":1.0},
          {"nombreColumna":"hmax","valor":null,"factor":100.0}
        ]}
        """.utf8)
}
