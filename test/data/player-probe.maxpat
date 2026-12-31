{
    "patcher": {
        "fileversion": 1,
        "appversion": {
            "architecture": "x64",
            "major": 8,
            "minor": 5,
            "modernui": 1,
            "revision": 5
        },
        "classnamespace": "box",
        "rect": [
            85,
            104,
            3909.2,
            16587.0
        ],
        "bglocked": 0,
        "openinpresentation": 0,
        "default_fontsize": 12,
        "default_fontface": 0,
        "default_fontname": "Arial",
        "gridonopen": 1,
        "gridsize": [
            15,
            15
        ],
        "gridsnaponopen": 1,
        "objectsnaponopen": 1,
        "statusbarvisible": 2,
        "toolbarvisible": 1,
        "lefttoolbarpinned": 0,
        "toptoolbarpinned": 0,
        "righttoolbarpinned": 0,
        "bottomtoolbarpinned": 0,
        "toolbars_unpinned_last_save": 0,
        "tallnewobj": 0,
        "boxanimatetime": 200,
        "enablehscroll": 1,
        "enablevscroll": 1,
        "devicewidth": 0,
        "description": "",
        "digest": "",
        "tags": "",
        "style": "",
        "subpatcher_template": "",
        "assistshowspatchername": 0,
        "boxes": [
            {
                "box": {
                    "id": "obj-1",
                    "maxclass": "gen.codebox~",
                    "numinlets": 1,
                    "numoutlets": 6,
                    "patching_rect": [
                        48.0,
                        1938.0,
                        288.4,
                        193.0
                    ],
                    "code": "History n;\r\nt = n - 4096;\r\non = max(0, min(1, t + 1));\r\np = phasor(samplerate / 64);\r\nout1 = on - max(0, min(1, t));\r\nout2 = on * (t * 0.25 - 4);\r\nout3 = on * lt(p, 0.5);\r\nout4 = on * 1000;\r\nout5 = on;\r\nout6 = gt(n, 8191);\r\nn = n + 1;\r\n",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal",
                        "signal",
                        "signal",
                        "signal",
                        "signal",
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-2",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        3508.0,
                        302.8,
                        95.0
                    ],
                    "code": "out1 = in1 > 0 ? phasor(in2) : 0;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-3",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        5081.0,
                        346.0,
                        95.0
                    ],
                    "code": "out1 = switch(in1 > 0, phasor(in2), 0);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-4",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        6654.0,
                        425.2,
                        95.0
                    ],
                    "code": "x = 0; if (in1 > 0) { x = phasor(in2); } out1 = x;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-5",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        8227.0,
                        252.4,
                        95.0
                    ],
                    "code": "out1 = wrap(in1, -1, 1.5);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-6",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9085.0,
                        252.4,
                        95.0
                    ],
                    "code": "out1 = fold(in1, -1, 1.5);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-7",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9228.0,
                        202.0,
                        95.0
                    ],
                    "code": "out1 = mod(in1, 3);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-8",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9371.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = in1 % 3;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-9",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9514.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = in1 % 0;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-10",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2078.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = in1 / 0;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-11",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2221.0,
                        202.0,
                        95.0
                    ],
                    "code": "out1 = pow(in1, 2);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-12",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2364.0,
                        216.4,
                        95.0
                    ],
                    "code": "out1 = pow(in1, 0.5);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-13",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2507.0,
                        202.0,
                        95.0
                    ],
                    "code": "out1 = pow(in1, 3);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-14",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2650.0,
                        209.2,
                        95.0
                    ],
                    "code": "out1 = pow(in1, -1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-15",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2793.0,
                        223.6,
                        95.0
                    ],
                    "code": "out1 = exp(in1 * 0.1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-16",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2936.0,
                        230.79999999999998,
                        95.0
                    ],
                    "code": "out1 = exp2(in1 * 0.1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-17",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        3079.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = ln(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-18",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        3222.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = log(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-19",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        3365.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = log2(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-20",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        3651.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = log10(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-21",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        3794.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = sqrt(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-22",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        3937.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = sin(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-23",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        4080.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = cos(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-24",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        4223.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = tan(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-25",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        4366.0,
                        238.0,
                        95.0
                    ],
                    "code": "out1 = asin(in1 * 0.25);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-26",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        4509.0,
                        238.0,
                        95.0
                    ],
                    "code": "out1 = acos(in1 * 0.25);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-27",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        4652.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = atan(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-28",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        4795.0,
                        216.4,
                        95.0
                    ],
                    "code": "out1 = atan2(in1, 2);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-29",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        4938.0,
                        230.79999999999998,
                        95.0
                    ],
                    "code": "out1 = sinh(in1 * 0.1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-30",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        5224.0,
                        230.79999999999998,
                        95.0
                    ],
                    "code": "out1 = cosh(in1 * 0.1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-31",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        5367.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = floor(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-32",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        5510.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = ceil(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-33",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        5653.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = trunc(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-34",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        5796.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = fract(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-35",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        5939.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = sign(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-36",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        6082.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = abs(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-37",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        6225.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = -in1;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-38",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        6368.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = ftom(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-39",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        6511.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = dbtoa(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-40",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        6797.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = atodb(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-41",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        6940.0,
                        252.4,
                        95.0
                    ],
                    "code": "out1 = mix(in1, 10, 0.25);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-42",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        7083.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = delta(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-43",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        7226.0,
                        245.2,
                        95.0
                    ],
                    "code": "out1 = clamp(in1, -1, 2);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-44",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        7369.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = in1 >= 0.5;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-45",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        7512.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = in1 <= 0.5;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-46",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        7655.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = in1 != 0.5;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-47",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        7798.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = in1 && in3;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-48",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        7941.0,
                        194.79999999999998,
                        95.0
                    ],
                    "code": "out1 = in1 || in3;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-49",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        8084.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = !in1;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-50",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        8370.0,
                        187.6,
                        95.0
                    ],
                    "code": "out1 = bool(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-51",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        8513.0,
                        360.4,
                        95.0
                    ],
                    "code": "Param g(2, min=0, max=4); out1 = in1 * g;\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-52",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        8656.0,
                        396.4,
                        95.0
                    ],
                    "code": "Delay d(16); d.write(in1); out1 = d.read(2.5);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-53",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        8799.0,
                        382.0,
                        95.0
                    ],
                    "code": "Delay d(16); out1 = d.read(1); d.write(in1);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-54",
                    "maxclass": "gen.codebox~",
                    "numinlets": 3,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        8942.0,
                        382.0,
                        95.0
                    ],
                    "code": "Delay d(16); d.write(in1); out1 = d.read(0);\r\nunused_in1 = in1;\r\nunused_in2 = in2;\r\nunused_in3 = in3;",
                    "fontname": "<Monospaced>",
                    "fontsize": 12,
                    "outlettype": [
                        "signal"
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-55",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9657.0,
                        37.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "abs~"
                }
            },
            {
                "box": {
                    "id": "obj-56",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9727.0,
                        36.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "cos~"
                }
            },
            {
                "box": {
                    "id": "obj-57",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9797.0,
                        44.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "trunc~"
                }
            },
            {
                "box": {
                    "id": "obj-58",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9867.0,
                        40.9,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "ftom~"
                }
            },
            {
                "box": {
                    "id": "obj-59",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        9937.0,
                        47.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "dbtoa~"
                }
            },
            {
                "box": {
                    "id": "obj-60",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10007.0,
                        47.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "atodb~"
                }
            },
            {
                "box": {
                    "id": "obj-61",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10077.0,
                        43.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "delta~"
                }
            },
            {
                "box": {
                    "id": "obj-62",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10147.0,
                        38.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "%~ 3"
                }
            },
            {
                "box": {
                    "id": "obj-63",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10217.0,
                        38.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "%~ 0"
                }
            },
            {
                "box": {
                    "id": "obj-64",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10287.0,
                        51.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": ">=~ 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-65",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10357.0,
                        51.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "<=~ 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-66",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10427.0,
                        49.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "pow~ 2"
                }
            },
            {
                "box": {
                    "id": "obj-67",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10497.0,
                        59.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "pow~ 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-68",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10567.0,
                        53.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "pow~ -2"
                }
            },
            {
                "box": {
                    "id": "obj-69",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10637.0,
                        49.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "pow~ 0"
                }
            },
            {
                "box": {
                    "id": "obj-70",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10707.0,
                        93.7,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "lores~ 1000 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-71",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10777.0,
                        93.7,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "lores~ 3000 0.9"
                }
            },
            {
                "box": {
                    "id": "obj-72",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10847.0,
                        77.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "lores~ 500 0"
                }
            },
            {
                "box": {
                    "id": "obj-73",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10917.0,
                        90.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "onepole~ 1000"
                }
            },
            {
                "box": {
                    "id": "obj-74",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        10987.0,
                        90.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "onepole~ 8000"
                }
            },
            {
                "box": {
                    "id": "obj-75",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11057.0,
                        111.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "rampsmooth~ 16 8"
                }
            },
            {
                "box": {
                    "id": "obj-76",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11127.0,
                        117.7,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "rampsmooth~ 50 50"
                }
            },
            {
                "box": {
                    "id": "obj-77",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11197.0,
                        104.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "rampsmooth~ 7 5"
                }
            },
            {
                "box": {
                    "id": "obj-78",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11267.0,
                        57.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sah~ 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-79",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11337.0,
                        38.9,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "saw~"
                }
            },
            {
                "box": {
                    "id": "obj-80",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11407.0,
                        28.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "tri~"
                }
            },
            {
                "box": {
                    "id": "obj-81",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11477.0,
                        37.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "rect~"
                }
            },
            {
                "box": {
                    "id": "obj-82",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11547.0,
                        64.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "tri~ 0 0.25"
                }
            },
            {
                "box": {
                    "id": "obj-83",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11617.0,
                        74.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "rect~ 0 0.25"
                }
            },
            {
                "box": {
                    "id": "obj-84",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14347.0,
                        42.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "*~ 0.1"
                }
            },
            {
                "box": {
                    "id": "obj-85",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4528.0,
                        38.9,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "saw~"
                }
            },
            {
                "box": {
                    "id": "obj-86",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14417.0,
                        42.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "*~ 0.1"
                }
            },
            {
                "box": {
                    "id": "obj-87",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4598.0,
                        28.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "tri~"
                }
            },
            {
                "box": {
                    "id": "obj-88",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14487.0,
                        42.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "*~ 0.1"
                }
            },
            {
                "box": {
                    "id": "obj-89",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4668.0,
                        37.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "rect~"
                }
            },
            {
                "box": {
                    "id": "obj-90",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14557.0,
                        42.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "*~ 0.1"
                }
            },
            {
                "box": {
                    "id": "obj-91",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4738.0,
                        64.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "tri~ 0 0.25"
                }
            },
            {
                "box": {
                    "id": "obj-92",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14627.0,
                        42.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "*~ 0.1"
                }
            },
            {
                "box": {
                    "id": "obj-93",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4808.0,
                        74.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "rect~ 0 0.25"
                }
            },
            {
                "box": {
                    "id": "obj-94",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2179.0,
                        43.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ 2"
                }
            },
            {
                "box": {
                    "id": "obj-95",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        11687.0,
                        51.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal",
                        "signal"
                    ],
                    "text": "gate~ 2"
                }
            },
            {
                "box": {
                    "id": "obj-96",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2249.0,
                        43.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ 2"
                }
            },
            {
                "box": {
                    "id": "obj-97",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        11757.0,
                        51.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal",
                        "signal"
                    ],
                    "text": "gate~ 2"
                }
            },
            {
                "box": {
                    "id": "obj-98",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14697.0,
                        67.0,
                        22.0
                    ],
                    "outlettype": [
                        "tapconnect"
                    ],
                    "text": "tapin~ 100"
                }
            },
            {
                "box": {
                    "id": "obj-99",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4878.0,
                        67.6,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "tapout~ 11"
                }
            },
            {
                "box": {
                    "id": "obj-100",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14277.0,
                        67.0,
                        22.0
                    ],
                    "outlettype": [
                        "tapconnect"
                    ],
                    "text": "tapin~ 100"
                }
            },
            {
                "box": {
                    "id": "obj-101",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4458.0,
                        91.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "tapout~ 12.505"
                }
            },
            {
                "box": {
                    "id": "obj-102",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        48.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1.9"
                }
            },
            {
                "box": {
                    "id": "obj-103",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        118.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "+ 60"
                }
            },
            {
                "box": {
                    "id": "obj-104",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        118.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-105",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        118.0,
                        86.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -1.9"
                }
            },
            {
                "box": {
                    "id": "obj-106",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        188.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "+ 60"
                }
            },
            {
                "box": {
                    "id": "obj-107",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        188.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-108",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        188.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1"
                }
            },
            {
                "box": {
                    "id": "obj-109",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        258.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "+ 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-110",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        258.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-111",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        258.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1"
                }
            },
            {
                "box": {
                    "id": "obj-112",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        328.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "- 3"
                }
            },
            {
                "box": {
                    "id": "obj-113",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        328.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-114",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        328.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1"
                }
            },
            {
                "box": {
                    "id": "obj-115",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        398.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "!- 3"
                }
            },
            {
                "box": {
                    "id": "obj-116",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        398.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-117",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        398.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1.9"
                }
            },
            {
                "box": {
                    "id": "obj-118",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        468.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "* 3"
                }
            },
            {
                "box": {
                    "id": "obj-119",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        468.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-120",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        468.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7"
                }
            },
            {
                "box": {
                    "id": "obj-121",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        538.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 2"
                }
            },
            {
                "box": {
                    "id": "obj-122",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        538.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-123",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        538.0,
                        76.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -7"
                }
            },
            {
                "box": {
                    "id": "obj-124",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        608.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 2"
                }
            },
            {
                "box": {
                    "id": "obj-125",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        608.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-126",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        608.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7"
                }
            },
            {
                "box": {
                    "id": "obj-127",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        678.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 0"
                }
            },
            {
                "box": {
                    "id": "obj-128",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        678.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-129",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        678.0,
                        76.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -7"
                }
            },
            {
                "box": {
                    "id": "obj-130",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        748.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 0"
                }
            },
            {
                "box": {
                    "id": "obj-131",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        748.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-132",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        748.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7"
                }
            },
            {
                "box": {
                    "id": "obj-133",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        818.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 0."
                }
            },
            {
                "box": {
                    "id": "obj-134",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        818.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-135",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        818.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7 0"
                }
            },
            {
                "box": {
                    "id": "obj-136",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        888.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 2"
                }
            },
            {
                "box": {
                    "id": "obj-137",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        888.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-138",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        888.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7 0"
                }
            },
            {
                "box": {
                    "id": "obj-139",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        958.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 2."
                }
            },
            {
                "box": {
                    "id": "obj-140",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        958.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-141",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        958.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7"
                }
            },
            {
                "box": {
                    "id": "obj-142",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1028.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "/ 2."
                }
            },
            {
                "box": {
                    "id": "obj-143",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1028.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-144",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1028.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2"
                }
            },
            {
                "box": {
                    "id": "obj-145",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1098.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "!/ 7"
                }
            },
            {
                "box": {
                    "id": "obj-146",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1098.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-147",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1098.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0"
                }
            },
            {
                "box": {
                    "id": "obj-148",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1168.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "!/ 7"
                }
            },
            {
                "box": {
                    "id": "obj-149",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1168.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-150",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1168.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0"
                }
            },
            {
                "box": {
                    "id": "obj-151",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1238.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "!/ 7."
                }
            },
            {
                "box": {
                    "id": "obj-152",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1238.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-153",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1238.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7"
                }
            },
            {
                "box": {
                    "id": "obj-154",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1308.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "% 5"
                }
            },
            {
                "box": {
                    "id": "obj-155",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1308.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-156",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1308.0,
                        76.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -7"
                }
            },
            {
                "box": {
                    "id": "obj-157",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1378.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "% 5"
                }
            },
            {
                "box": {
                    "id": "obj-158",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1378.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-159",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1378.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7"
                }
            },
            {
                "box": {
                    "id": "obj-160",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1448.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "% 0"
                }
            },
            {
                "box": {
                    "id": "obj-161",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1448.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-162",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1448.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7 0"
                }
            },
            {
                "box": {
                    "id": "obj-163",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1518.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "% 5"
                }
            },
            {
                "box": {
                    "id": "obj-164",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1518.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-165",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1518.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2.5"
                }
            },
            {
                "box": {
                    "id": "obj-166",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1588.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "== 2"
                }
            },
            {
                "box": {
                    "id": "obj-167",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1588.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-168",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1588.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2.5"
                }
            },
            {
                "box": {
                    "id": "obj-169",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1658.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "!= 2"
                }
            },
            {
                "box": {
                    "id": "obj-170",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1658.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-171",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1658.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1.5"
                }
            },
            {
                "box": {
                    "id": "obj-172",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1728.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "< 2"
                }
            },
            {
                "box": {
                    "id": "obj-173",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1728.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-174",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1728.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2.5"
                }
            },
            {
                "box": {
                    "id": "obj-175",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1798.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "> 2"
                }
            },
            {
                "box": {
                    "id": "obj-176",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1798.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-177",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1798.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2.5"
                }
            },
            {
                "box": {
                    "id": "obj-178",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1868.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "<= 2"
                }
            },
            {
                "box": {
                    "id": "obj-179",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1868.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-180",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        1868.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1.5"
                }
            },
            {
                "box": {
                    "id": "obj-181",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        1938.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": ">= 2"
                }
            },
            {
                "box": {
                    "id": "obj-182",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        1938.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-183",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2319.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1"
                }
            },
            {
                "box": {
                    "id": "obj-184",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11827.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "&& 2"
                }
            },
            {
                "box": {
                    "id": "obj-185",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2008.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-186",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2389.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0"
                }
            },
            {
                "box": {
                    "id": "obj-187",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11897.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "|| 0"
                }
            },
            {
                "box": {
                    "id": "obj-188",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2078.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-189",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2459.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7"
                }
            },
            {
                "box": {
                    "id": "obj-190",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        11967.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "minimum 5"
                }
            },
            {
                "box": {
                    "id": "obj-191",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2148.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-192",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2529.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 7.5"
                }
            },
            {
                "box": {
                    "id": "obj-193",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12037.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "maximum 5"
                }
            },
            {
                "box": {
                    "id": "obj-194",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2218.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-195",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2599.0,
                        76.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -3"
                }
            },
            {
                "box": {
                    "id": "obj-196",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12107.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "abs"
                }
            },
            {
                "box": {
                    "id": "obj-197",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2288.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-198",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2669.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2"
                }
            },
            {
                "box": {
                    "id": "obj-199",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12177.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "sqrt"
                }
            },
            {
                "box": {
                    "id": "obj-200",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2358.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-201",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2739.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 3"
                }
            },
            {
                "box": {
                    "id": "obj-202",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12247.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "pow 2"
                }
            },
            {
                "box": {
                    "id": "obj-203",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2428.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-204",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2809.0,
                        75.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2."
                }
            },
            {
                "box": {
                    "id": "obj-205",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12317.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "pow 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-206",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2498.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-207",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2879.0,
                        79.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -2."
                }
            },
            {
                "box": {
                    "id": "obj-208",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12387.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "pow 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-209",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2568.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-210",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        2949.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 60"
                }
            },
            {
                "box": {
                    "id": "obj-211",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12457.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "mtof"
                }
            },
            {
                "box": {
                    "id": "obj-212",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2638.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-213",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3019.0,
                        88.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 60.5"
                }
            },
            {
                "box": {
                    "id": "obj-214",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12527.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "mtof"
                }
            },
            {
                "box": {
                    "id": "obj-215",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2708.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-216",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3089.0,
                        85.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 445"
                }
            },
            {
                "box": {
                    "id": "obj-217",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12597.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "ftom"
                }
            },
            {
                "box": {
                    "id": "obj-218",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2778.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-219",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3159.0,
                        88.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 445."
                }
            },
            {
                "box": {
                    "id": "obj-220",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12667.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "ftom"
                }
            },
            {
                "box": {
                    "id": "obj-221",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2848.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-222",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3229.0,
                        88.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 445."
                }
            },
            {
                "box": {
                    "id": "obj-223",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12737.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "ftom 0."
                }
            },
            {
                "box": {
                    "id": "obj-224",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2918.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-225",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3299.0,
                        75.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0."
                }
            },
            {
                "box": {
                    "id": "obj-226",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12807.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "ftom 0."
                }
            },
            {
                "box": {
                    "id": "obj-227",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        2988.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-228",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3369.0,
                        79.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -1."
                }
            },
            {
                "box": {
                    "id": "obj-229",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12877.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "ftom 0."
                }
            },
            {
                "box": {
                    "id": "obj-230",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3058.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-231",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3439.0,
                        76.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -6"
                }
            },
            {
                "box": {
                    "id": "obj-232",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        12947.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "dbtoa"
                }
            },
            {
                "box": {
                    "id": "obj-233",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3128.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-234",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3509.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-235",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13017.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "atodb"
                }
            },
            {
                "box": {
                    "id": "obj-236",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3198.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-237",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3579.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0"
                }
            },
            {
                "box": {
                    "id": "obj-238",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13087.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "atodb"
                }
            },
            {
                "box": {
                    "id": "obj-239",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3268.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-240",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3649.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 12"
                }
            },
            {
                "box": {
                    "id": "obj-241",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13157.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "clip 0 10"
                }
            },
            {
                "box": {
                    "id": "obj-242",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3338.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-243",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3719.0,
                        86.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -1.5"
                }
            },
            {
                "box": {
                    "id": "obj-244",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13227.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "clip 0 10"
                }
            },
            {
                "box": {
                    "id": "obj-245",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3408.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-246",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3789.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 5"
                }
            },
            {
                "box": {
                    "id": "obj-247",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13297.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "clip 10 0"
                }
            },
            {
                "box": {
                    "id": "obj-248",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3478.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-249",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3859.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 64"
                }
            },
            {
                "box": {
                    "id": "obj-250",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13367.0,
                        98.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 127 0 10"
                }
            },
            {
                "box": {
                    "id": "obj-251",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3548.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-252",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3929.0,
                        85.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 200"
                }
            },
            {
                "box": {
                    "id": "obj-253",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13437.0,
                        98.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 127 0 10"
                }
            },
            {
                "box": {
                    "id": "obj-254",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3618.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-255",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        3999.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 64"
                }
            },
            {
                "box": {
                    "id": "obj-256",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13507.0,
                        98.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 127 0. 1."
                }
            },
            {
                "box": {
                    "id": "obj-257",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3688.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-258",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4069.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 64"
                }
            },
            {
                "box": {
                    "id": "obj-259",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13577.0,
                        112.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 127 0. 1. 2."
                }
            },
            {
                "box": {
                    "id": "obj-260",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3758.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-261",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4139.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 64"
                }
            },
            {
                "box": {
                    "id": "obj-262",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13647.0,
                        125.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 127 0. 1. 1.05"
                }
            },
            {
                "box": {
                    "id": "obj-263",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3828.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-264",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4209.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0"
                }
            },
            {
                "box": {
                    "id": "obj-265",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13717.0,
                        125.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 127 0. 1. 1.05"
                }
            },
            {
                "box": {
                    "id": "obj-266",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3898.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-267",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4279.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 15"
                }
            },
            {
                "box": {
                    "id": "obj-268",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13787.0,
                        118.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 10 20 5. 7. 1.5"
                }
            },
            {
                "box": {
                    "id": "obj-269",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        3968.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-270",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4349.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 10"
                }
            },
            {
                "box": {
                    "id": "obj-271",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13857.0,
                        118.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 10 20 5. 7. 1.5"
                }
            },
            {
                "box": {
                    "id": "obj-272",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4038.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-273",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4419.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 8"
                }
            },
            {
                "box": {
                    "id": "obj-274",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13927.0,
                        118.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 10 20 5. 7. 1.5"
                }
            },
            {
                "box": {
                    "id": "obj-275",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4108.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-276",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4489.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 22"
                }
            },
            {
                "box": {
                    "id": "obj-277",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        13997.0,
                        118.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 10 20 5. 7. 1.5"
                }
            },
            {
                "box": {
                    "id": "obj-278",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4178.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-279",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4559.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 4"
                }
            },
            {
                "box": {
                    "id": "obj-280",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14067.0,
                        112.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 10 5. 7. 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-281",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4248.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-282",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4629.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 15"
                }
            },
            {
                "box": {
                    "id": "obj-283",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14137.0,
                        118.7,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 20 10 5. 7. 1.5"
                }
            },
            {
                "box": {
                    "id": "obj-284",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4318.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-285",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4699.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 64"
                }
            },
            {
                "box": {
                    "id": "obj-286",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14207.0,
                        173.5,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0 127 0. 1. 2. @classic 0"
                }
            },
            {
                "box": {
                    "id": "obj-287",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4388.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-288",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4769.0,
                        88.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0.55"
                }
            },
            {
                "box": {
                    "id": "obj-289",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14767.0,
                        92.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "scale 0. 1. 0 10"
                }
            },
            {
                "box": {
                    "id": "obj-290",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        4948.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-291",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4839.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2.9"
                }
            },
            {
                "box": {
                    "id": "obj-292",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14837.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "int"
                }
            },
            {
                "box": {
                    "id": "obj-293",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5018.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-294",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4909.0,
                        86.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess -2.9"
                }
            },
            {
                "box": {
                    "id": "obj-295",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14907.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "int"
                }
            },
            {
                "box": {
                    "id": "obj-296",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5088.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-297",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        4979.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2"
                }
            },
            {
                "box": {
                    "id": "obj-298",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        14977.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "float"
                }
            },
            {
                "box": {
                    "id": "obj-299",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5158.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-300",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5049.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 3"
                }
            },
            {
                "box": {
                    "id": "obj-301",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        15047.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "change"
                }
            },
            {
                "box": {
                    "id": "obj-302",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5228.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-303",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5119.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 3"
                }
            },
            {
                "box": {
                    "id": "obj-304",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        15117.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "split 0 5"
                }
            },
            {
                "box": {
                    "id": "obj-305",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5298.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-306",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5189.0,
                        92.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess bang"
                }
            },
            {
                "box": {
                    "id": "obj-307",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        15187.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "random 1"
                }
            },
            {
                "box": {
                    "id": "obj-308",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5368.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-309",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5259.0,
                        92.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess bang"
                }
            },
            {
                "box": {
                    "id": "obj-310",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        15257.0,
                        75.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "counter 3 5"
                }
            },
            {
                "box": {
                    "id": "obj-311",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5438.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-312",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5329.0,
                        92.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess bang"
                }
            },
            {
                "box": {
                    "id": "obj-313",
                    "maxclass": "newobj",
                    "numinlets": 5,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        15327.0,
                        80.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "counter 1 3 5"
                }
            },
            {
                "box": {
                    "id": "obj-314",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5508.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-315",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5399.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2.9"
                }
            },
            {
                "box": {
                    "id": "obj-316",
                    "maxclass": "number",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15397.0,
                        60.0,
                        22.0
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-317",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5578.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-318",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5469.0,
                        85.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 900"
                }
            },
            {
                "box": {
                    "id": "obj-319",
                    "maxclass": "number",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15467.0,
                        60.0,
                        22.0
                    ],
                    "maximum": 10
                }
            },
            {
                "box": {
                    "id": "obj-320",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5648.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-321",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5539.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 1"
                }
            },
            {
                "box": {
                    "id": "obj-322",
                    "maxclass": "number",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15537.0,
                        60.0,
                        22.0
                    ],
                    "minimum": 2
                }
            },
            {
                "box": {
                    "id": "obj-323",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5718.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-324",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5609.0,
                        88.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 2.75"
                }
            },
            {
                "box": {
                    "id": "obj-325",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15607.0,
                        60.0,
                        22.0
                    ],
                    "maximum": 2.5
                }
            },
            {
                "box": {
                    "id": "obj-326",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5788.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-327",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5679.0,
                        85.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 900"
                }
            },
            {
                "box": {
                    "id": "obj-328",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15677.0,
                        60.0,
                        22.0
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-329",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5858.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-330",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5749.0,
                        85.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 900"
                }
            },
            {
                "box": {
                    "id": "obj-331",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15747.0,
                        60.0,
                        22.0
                    ],
                    "size": 1000
                }
            },
            {
                "box": {
                    "id": "obj-332",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5928.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-333",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5819.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 3"
                }
            },
            {
                "box": {
                    "id": "obj-334",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15817.0,
                        60.0,
                        22.0
                    ],
                    "min": 5,
                    "mult": 10,
                    "size": 11
                }
            },
            {
                "box": {
                    "id": "obj-335",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        5998.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-336",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5889.0,
                        78.6,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 99"
                }
            },
            {
                "box": {
                    "id": "obj-337",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15887.0,
                        60.0,
                        22.0
                    ],
                    "min": 5,
                    "size": 11
                }
            },
            {
                "box": {
                    "id": "obj-338",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6068.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-339",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        5959.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 3.7"
                }
            },
            {
                "box": {
                    "id": "obj-340",
                    "maxclass": "dial",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        15957.0,
                        60.0,
                        22.0
                    ],
                    "min": 5,
                    "mult": 10,
                    "size": 11
                }
            },
            {
                "box": {
                    "id": "obj-341",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6138.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-342",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6029.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-343",
                    "maxclass": "dial",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16027.0,
                        60.0,
                        22.0
                    ],
                    "floatoutput": 1,
                    "size": 1
                }
            },
            {
                "box": {
                    "id": "obj-344",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6208.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-345",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6099.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 5"
                }
            },
            {
                "box": {
                    "id": "obj-346",
                    "maxclass": "dial",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16097.0,
                        60.0,
                        22.0
                    ],
                    "floatoutput": 1,
                    "size": 1
                }
            },
            {
                "box": {
                    "id": "obj-347",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6278.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-348",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6169.0,
                        82.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 0.5"
                }
            },
            {
                "box": {
                    "id": "obj-349",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16167.0,
                        60.0,
                        22.0
                    ],
                    "floatoutput": 1,
                    "min": 0.25,
                    "mult": 3,
                    "size": 1
                }
            },
            {
                "box": {
                    "id": "obj-350",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6348.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-351",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6239.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 5"
                }
            },
            {
                "box": {
                    "id": "obj-352",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16237.0,
                        60.0,
                        22.0
                    ],
                    "floatoutput": 1,
                    "size": 2
                }
            },
            {
                "box": {
                    "id": "obj-353",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6418.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-354",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6309.0,
                        85.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 900"
                }
            },
            {
                "box": {
                    "id": "obj-355",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16307.0,
                        60.0,
                        22.0
                    ],
                    "floatoutput": 1
                }
            },
            {
                "box": {
                    "id": "obj-356",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6488.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-357",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6379.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 3"
                }
            },
            {
                "box": {
                    "id": "obj-358",
                    "maxclass": "slider",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16377.0,
                        60.0,
                        22.0
                    ],
                    "mult": 0.5,
                    "size": 11
                }
            },
            {
                "box": {
                    "id": "obj-359",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6558.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-360",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6449.0,
                        72.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadmess 5"
                }
            },
            {
                "box": {
                    "id": "obj-361",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16447.0,
                        60.0,
                        22.0
                    ]
                }
            },
            {
                "box": {
                    "id": "obj-362",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6628.0,
                        60.3,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "sig~ -999"
                }
            },
            {
                "box": {
                    "id": "obj-363",
                    "maxclass": "newobj",
                    "numinlets": 183,
                    "numoutlets": 1,
                    "patching_rect": [
                        384.4,
                        2008.0,
                        2745.0,
                        22.0
                    ],
                    "outlettype": [
                        "signal"
                    ],
                    "text": "record~ probe 183"
                }
            },
            {
                "box": {
                    "id": "obj-364",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        3725.5,
                        229.0,
                        135.7,
                        22.0
                    ],
                    "outlettype": [
                        "",
                        ""
                    ],
                    "text": "buffer~ probe 1000 183"
                }
            },
            {
                "box": {
                    "id": "obj-365",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "patching_rect": [
                        48.0,
                        6519.0,
                        60.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "loadbang"
                }
            },
            {
                "box": {
                    "id": "obj-366",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        16517.0,
                        64.6,
                        22.0
                    ],
                    "outlettype": [
                        "",
                        ""
                    ],
                    "text": "trigger b b"
                }
            },
            {
                "box": {
                    "id": "obj-367",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6768.0,
                        63.3,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "; dsp start"
                }
            },
            {
                "box": {
                    "id": "obj-368",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        6698.0,
                        30.0,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "1"
                }
            },
            {
                "box": {
                    "id": "obj-369",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "patching_rect": [
                        384.4,
                        48.0,
                        44.3,
                        22.0
                    ],
                    "outlettype": [
                        "bang",
                        "bang"
                    ],
                    "text": "edge~"
                }
            },
            {
                "box": {
                    "id": "obj-370",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "patching_rect": [
                        3177.4,
                        48.0,
                        500.1,
                        22.0
                    ],
                    "outlettype": [
                        ""
                    ],
                    "text": "samptype float32, writewave player-probe.wav"
                }
            }
        ],
        "lines": [
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-2",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-2",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-2",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-3",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-3",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-3",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-4",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-4",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-4",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-5",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-5",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-5",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-6",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-6",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-6",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-7",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-7",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-7",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-8",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-8",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-8",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-9",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-9",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-9",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-10",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-10",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-10",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-11",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-11",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-11",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-12",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-12",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-12",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-13",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-13",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-13",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-14",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-14",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-14",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-15",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-15",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-15",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-16",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-16",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-16",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-17",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-17",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-17",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-18",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-18",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-18",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-19",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-19",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-19",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-20",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-20",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-20",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-21",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-21",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-21",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-22",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-22",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-22",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-23",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-23",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-23",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-24",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-24",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-24",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-25",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-25",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-25",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-26",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-26",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-26",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-27",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-27",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-27",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-28",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-28",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-28",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-29",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-29",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-29",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-30",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-30",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-30",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-31",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-31",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-31",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-32",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-32",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-32",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-33",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-33",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-33",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-34",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-34",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-34",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-35",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-35",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-35",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-36",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-36",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-36",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-37",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-37",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-37",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-38",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-38",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-38",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-39",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-39",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-39",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-40",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-40",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-40",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-41",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-41",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-41",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-42",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-42",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-42",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-43",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-43",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-43",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-44",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-44",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-44",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-45",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-45",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-45",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-46",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-46",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-46",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-47",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-47",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-47",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-48",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-48",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-48",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-49",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-49",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-49",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-50",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-50",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-50",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-51",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-51",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-51",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-52",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-52",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-52",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-53",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-53",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-53",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-54",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-54",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-54",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-55",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-56",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-57",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-58",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-59",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-60",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-61",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-62",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-63",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-64",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-65",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-66",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-67",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-68",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-69",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        0
                    ],
                    "destination": [
                        "obj-70",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        0
                    ],
                    "destination": [
                        "obj-71",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        0
                    ],
                    "destination": [
                        "obj-72",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        0
                    ],
                    "destination": [
                        "obj-73",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        0
                    ],
                    "destination": [
                        "obj-74",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-75",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-76",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-77",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-78",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-78",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-79",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-80",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-81",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-82",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-83",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-84",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-84",
                        0
                    ],
                    "destination": [
                        "obj-85",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-86",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-86",
                        0
                    ],
                    "destination": [
                        "obj-87",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-88",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-88",
                        0
                    ],
                    "destination": [
                        "obj-89",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-90",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-90",
                        0
                    ],
                    "destination": [
                        "obj-91",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-92",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-92",
                        0
                    ],
                    "destination": [
                        "obj-93",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-94",
                        0
                    ],
                    "destination": [
                        "obj-95",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-95",
                        1
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-96",
                        0
                    ],
                    "destination": [
                        "obj-97",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-97",
                        1
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-98",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-98",
                        0
                    ],
                    "destination": [
                        "obj-99",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-100",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-100",
                        0
                    ],
                    "destination": [
                        "obj-101",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-102",
                        0
                    ],
                    "destination": [
                        "obj-103",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-103",
                        0
                    ],
                    "destination": [
                        "obj-104",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-105",
                        0
                    ],
                    "destination": [
                        "obj-106",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-106",
                        0
                    ],
                    "destination": [
                        "obj-107",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-108",
                        0
                    ],
                    "destination": [
                        "obj-109",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-109",
                        0
                    ],
                    "destination": [
                        "obj-110",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-111",
                        0
                    ],
                    "destination": [
                        "obj-112",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-112",
                        0
                    ],
                    "destination": [
                        "obj-113",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-114",
                        0
                    ],
                    "destination": [
                        "obj-115",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-115",
                        0
                    ],
                    "destination": [
                        "obj-116",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-117",
                        0
                    ],
                    "destination": [
                        "obj-118",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-118",
                        0
                    ],
                    "destination": [
                        "obj-119",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-120",
                        0
                    ],
                    "destination": [
                        "obj-121",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-121",
                        0
                    ],
                    "destination": [
                        "obj-122",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-123",
                        0
                    ],
                    "destination": [
                        "obj-124",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-124",
                        0
                    ],
                    "destination": [
                        "obj-125",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-126",
                        0
                    ],
                    "destination": [
                        "obj-127",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-127",
                        0
                    ],
                    "destination": [
                        "obj-128",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-129",
                        0
                    ],
                    "destination": [
                        "obj-130",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-130",
                        0
                    ],
                    "destination": [
                        "obj-131",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-132",
                        0
                    ],
                    "destination": [
                        "obj-133",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-133",
                        0
                    ],
                    "destination": [
                        "obj-134",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-135",
                        0
                    ],
                    "destination": [
                        "obj-136",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-136",
                        0
                    ],
                    "destination": [
                        "obj-137",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-138",
                        0
                    ],
                    "destination": [
                        "obj-139",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-139",
                        0
                    ],
                    "destination": [
                        "obj-140",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-141",
                        0
                    ],
                    "destination": [
                        "obj-142",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-142",
                        0
                    ],
                    "destination": [
                        "obj-143",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-144",
                        0
                    ],
                    "destination": [
                        "obj-145",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-145",
                        0
                    ],
                    "destination": [
                        "obj-146",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-147",
                        0
                    ],
                    "destination": [
                        "obj-148",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-148",
                        0
                    ],
                    "destination": [
                        "obj-149",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-150",
                        0
                    ],
                    "destination": [
                        "obj-151",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-151",
                        0
                    ],
                    "destination": [
                        "obj-152",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-153",
                        0
                    ],
                    "destination": [
                        "obj-154",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-154",
                        0
                    ],
                    "destination": [
                        "obj-155",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-156",
                        0
                    ],
                    "destination": [
                        "obj-157",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-157",
                        0
                    ],
                    "destination": [
                        "obj-158",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-159",
                        0
                    ],
                    "destination": [
                        "obj-160",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-160",
                        0
                    ],
                    "destination": [
                        "obj-161",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-162",
                        0
                    ],
                    "destination": [
                        "obj-163",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-163",
                        0
                    ],
                    "destination": [
                        "obj-164",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-165",
                        0
                    ],
                    "destination": [
                        "obj-166",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-166",
                        0
                    ],
                    "destination": [
                        "obj-167",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-168",
                        0
                    ],
                    "destination": [
                        "obj-169",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-169",
                        0
                    ],
                    "destination": [
                        "obj-170",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-171",
                        0
                    ],
                    "destination": [
                        "obj-172",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-172",
                        0
                    ],
                    "destination": [
                        "obj-173",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-174",
                        0
                    ],
                    "destination": [
                        "obj-175",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-175",
                        0
                    ],
                    "destination": [
                        "obj-176",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-177",
                        0
                    ],
                    "destination": [
                        "obj-178",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-178",
                        0
                    ],
                    "destination": [
                        "obj-179",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-180",
                        0
                    ],
                    "destination": [
                        "obj-181",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-181",
                        0
                    ],
                    "destination": [
                        "obj-182",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-183",
                        0
                    ],
                    "destination": [
                        "obj-184",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-184",
                        0
                    ],
                    "destination": [
                        "obj-185",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-186",
                        0
                    ],
                    "destination": [
                        "obj-187",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-187",
                        0
                    ],
                    "destination": [
                        "obj-188",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-189",
                        0
                    ],
                    "destination": [
                        "obj-190",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-190",
                        0
                    ],
                    "destination": [
                        "obj-191",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-192",
                        0
                    ],
                    "destination": [
                        "obj-193",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-193",
                        0
                    ],
                    "destination": [
                        "obj-194",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-195",
                        0
                    ],
                    "destination": [
                        "obj-196",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-196",
                        0
                    ],
                    "destination": [
                        "obj-197",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-198",
                        0
                    ],
                    "destination": [
                        "obj-199",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-199",
                        0
                    ],
                    "destination": [
                        "obj-200",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-201",
                        0
                    ],
                    "destination": [
                        "obj-202",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-202",
                        0
                    ],
                    "destination": [
                        "obj-203",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-204",
                        0
                    ],
                    "destination": [
                        "obj-205",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-205",
                        0
                    ],
                    "destination": [
                        "obj-206",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-207",
                        0
                    ],
                    "destination": [
                        "obj-208",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-208",
                        0
                    ],
                    "destination": [
                        "obj-209",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-210",
                        0
                    ],
                    "destination": [
                        "obj-211",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-211",
                        0
                    ],
                    "destination": [
                        "obj-212",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-213",
                        0
                    ],
                    "destination": [
                        "obj-214",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-214",
                        0
                    ],
                    "destination": [
                        "obj-215",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-216",
                        0
                    ],
                    "destination": [
                        "obj-217",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-217",
                        0
                    ],
                    "destination": [
                        "obj-218",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-219",
                        0
                    ],
                    "destination": [
                        "obj-220",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-220",
                        0
                    ],
                    "destination": [
                        "obj-221",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-222",
                        0
                    ],
                    "destination": [
                        "obj-223",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-223",
                        0
                    ],
                    "destination": [
                        "obj-224",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-225",
                        0
                    ],
                    "destination": [
                        "obj-226",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-226",
                        0
                    ],
                    "destination": [
                        "obj-227",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-228",
                        0
                    ],
                    "destination": [
                        "obj-229",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-229",
                        0
                    ],
                    "destination": [
                        "obj-230",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-231",
                        0
                    ],
                    "destination": [
                        "obj-232",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-232",
                        0
                    ],
                    "destination": [
                        "obj-233",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-234",
                        0
                    ],
                    "destination": [
                        "obj-235",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-235",
                        0
                    ],
                    "destination": [
                        "obj-236",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-237",
                        0
                    ],
                    "destination": [
                        "obj-238",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-238",
                        0
                    ],
                    "destination": [
                        "obj-239",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-240",
                        0
                    ],
                    "destination": [
                        "obj-241",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-241",
                        0
                    ],
                    "destination": [
                        "obj-242",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-243",
                        0
                    ],
                    "destination": [
                        "obj-244",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-244",
                        0
                    ],
                    "destination": [
                        "obj-245",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-246",
                        0
                    ],
                    "destination": [
                        "obj-247",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-247",
                        0
                    ],
                    "destination": [
                        "obj-248",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-249",
                        0
                    ],
                    "destination": [
                        "obj-250",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-250",
                        0
                    ],
                    "destination": [
                        "obj-251",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-252",
                        0
                    ],
                    "destination": [
                        "obj-253",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-253",
                        0
                    ],
                    "destination": [
                        "obj-254",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-255",
                        0
                    ],
                    "destination": [
                        "obj-256",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-256",
                        0
                    ],
                    "destination": [
                        "obj-257",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-258",
                        0
                    ],
                    "destination": [
                        "obj-259",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-259",
                        0
                    ],
                    "destination": [
                        "obj-260",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-261",
                        0
                    ],
                    "destination": [
                        "obj-262",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-262",
                        0
                    ],
                    "destination": [
                        "obj-263",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-264",
                        0
                    ],
                    "destination": [
                        "obj-265",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-265",
                        0
                    ],
                    "destination": [
                        "obj-266",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-267",
                        0
                    ],
                    "destination": [
                        "obj-268",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-268",
                        0
                    ],
                    "destination": [
                        "obj-269",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-270",
                        0
                    ],
                    "destination": [
                        "obj-271",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-271",
                        0
                    ],
                    "destination": [
                        "obj-272",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-273",
                        0
                    ],
                    "destination": [
                        "obj-274",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-274",
                        0
                    ],
                    "destination": [
                        "obj-275",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-276",
                        0
                    ],
                    "destination": [
                        "obj-277",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-277",
                        0
                    ],
                    "destination": [
                        "obj-278",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-279",
                        0
                    ],
                    "destination": [
                        "obj-280",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-280",
                        0
                    ],
                    "destination": [
                        "obj-281",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-282",
                        0
                    ],
                    "destination": [
                        "obj-283",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-283",
                        0
                    ],
                    "destination": [
                        "obj-284",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-285",
                        0
                    ],
                    "destination": [
                        "obj-286",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-286",
                        0
                    ],
                    "destination": [
                        "obj-287",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-288",
                        0
                    ],
                    "destination": [
                        "obj-289",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-289",
                        0
                    ],
                    "destination": [
                        "obj-290",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-291",
                        0
                    ],
                    "destination": [
                        "obj-292",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-292",
                        0
                    ],
                    "destination": [
                        "obj-293",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-294",
                        0
                    ],
                    "destination": [
                        "obj-295",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-295",
                        0
                    ],
                    "destination": [
                        "obj-296",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-297",
                        0
                    ],
                    "destination": [
                        "obj-298",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-298",
                        0
                    ],
                    "destination": [
                        "obj-299",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-300",
                        0
                    ],
                    "destination": [
                        "obj-301",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-301",
                        0
                    ],
                    "destination": [
                        "obj-302",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-303",
                        0
                    ],
                    "destination": [
                        "obj-304",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-304",
                        0
                    ],
                    "destination": [
                        "obj-305",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-306",
                        0
                    ],
                    "destination": [
                        "obj-307",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-307",
                        0
                    ],
                    "destination": [
                        "obj-308",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-309",
                        0
                    ],
                    "destination": [
                        "obj-310",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-310",
                        0
                    ],
                    "destination": [
                        "obj-311",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-312",
                        0
                    ],
                    "destination": [
                        "obj-313",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-313",
                        0
                    ],
                    "destination": [
                        "obj-314",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-315",
                        0
                    ],
                    "destination": [
                        "obj-316",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-316",
                        0
                    ],
                    "destination": [
                        "obj-317",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-318",
                        0
                    ],
                    "destination": [
                        "obj-319",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-319",
                        0
                    ],
                    "destination": [
                        "obj-320",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-321",
                        0
                    ],
                    "destination": [
                        "obj-322",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-322",
                        0
                    ],
                    "destination": [
                        "obj-323",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-324",
                        0
                    ],
                    "destination": [
                        "obj-325",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-325",
                        0
                    ],
                    "destination": [
                        "obj-326",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-327",
                        0
                    ],
                    "destination": [
                        "obj-328",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-328",
                        0
                    ],
                    "destination": [
                        "obj-329",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-330",
                        0
                    ],
                    "destination": [
                        "obj-331",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-331",
                        0
                    ],
                    "destination": [
                        "obj-332",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-333",
                        0
                    ],
                    "destination": [
                        "obj-334",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-334",
                        0
                    ],
                    "destination": [
                        "obj-335",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-336",
                        0
                    ],
                    "destination": [
                        "obj-337",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-337",
                        0
                    ],
                    "destination": [
                        "obj-338",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-339",
                        0
                    ],
                    "destination": [
                        "obj-340",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-340",
                        0
                    ],
                    "destination": [
                        "obj-341",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-342",
                        0
                    ],
                    "destination": [
                        "obj-343",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-343",
                        0
                    ],
                    "destination": [
                        "obj-344",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-345",
                        0
                    ],
                    "destination": [
                        "obj-346",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-346",
                        0
                    ],
                    "destination": [
                        "obj-347",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-348",
                        0
                    ],
                    "destination": [
                        "obj-349",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-349",
                        0
                    ],
                    "destination": [
                        "obj-350",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-351",
                        0
                    ],
                    "destination": [
                        "obj-352",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-352",
                        0
                    ],
                    "destination": [
                        "obj-353",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-354",
                        0
                    ],
                    "destination": [
                        "obj-355",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-355",
                        0
                    ],
                    "destination": [
                        "obj-356",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-357",
                        0
                    ],
                    "destination": [
                        "obj-358",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-358",
                        0
                    ],
                    "destination": [
                        "obj-359",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-360",
                        0
                    ],
                    "destination": [
                        "obj-361",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-361",
                        0
                    ],
                    "destination": [
                        "obj-362",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        1
                    ],
                    "destination": [
                        "obj-363",
                        1
                    ],
                    "order": 1
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        2
                    ],
                    "destination": [
                        "obj-363",
                        2
                    ],
                    "order": 2
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        3
                    ],
                    "destination": [
                        "obj-363",
                        3
                    ],
                    "order": 3
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        4
                    ],
                    "destination": [
                        "obj-363",
                        4
                    ],
                    "order": 4
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-2",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        5
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-3",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        6
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-4",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        7
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-5",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        8
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-6",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        9
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-7",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        10
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-8",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        11
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-9",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        12
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-10",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        13
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-11",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        14
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-12",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        15
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-13",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        16
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-14",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        17
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-15",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        18
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-16",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        19
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-17",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        20
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-18",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        21
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-19",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        22
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-20",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        23
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-21",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        24
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-22",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        25
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-23",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        26
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-24",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        27
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-25",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        28
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-26",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        29
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-27",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        30
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-28",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        31
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-29",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        32
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-30",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        33
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-31",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        34
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-32",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        35
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-33",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        36
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-34",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        37
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-35",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        38
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-36",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        39
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-37",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        40
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-38",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        41
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-39",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        42
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-40",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        43
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-41",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        44
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-42",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        45
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-43",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        46
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-44",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        47
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-45",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        48
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-46",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        49
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-47",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        50
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-48",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        51
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-49",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        52
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-50",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        53
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-51",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        54
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-52",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        55
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-53",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        56
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-54",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        57
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-55",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        58
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-56",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        59
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-57",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        60
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-58",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        61
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-59",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        62
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-60",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        63
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-61",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        64
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-62",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        65
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-63",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        66
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-64",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        67
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-65",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        68
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-66",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        69
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-67",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        70
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-68",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        71
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-69",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        72
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-70",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        73
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-71",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        74
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-72",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        75
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-73",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        76
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-74",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        77
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-75",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        78
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-76",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        79
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-77",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        80
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-78",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        81
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-79",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        82
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-80",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        83
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-81",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        84
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-82",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        85
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-83",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        86
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-85",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        87
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-87",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        88
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-89",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        89
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-91",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        90
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-93",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        91
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-95",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        92
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-97",
                        1
                    ],
                    "destination": [
                        "obj-363",
                        93
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-99",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        94
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-101",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        95
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-104",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        96
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-107",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        97
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-110",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        98
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-113",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        99
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-116",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        100
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-119",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        101
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-122",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        102
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-125",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        103
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-128",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        104
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-131",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        105
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-134",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        106
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-137",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        107
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-140",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        108
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-143",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        109
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-146",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        110
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-149",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        111
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-152",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        112
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-155",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        113
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-158",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        114
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-161",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        115
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-164",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        116
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-167",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        117
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-170",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        118
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-173",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        119
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-176",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        120
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-179",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        121
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-182",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        122
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-185",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        123
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-188",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        124
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-191",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        125
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-194",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        126
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-197",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        127
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-200",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        128
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-203",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        129
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-206",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        130
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-209",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        131
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-212",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        132
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-215",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        133
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-218",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        134
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-221",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        135
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-224",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        136
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-227",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        137
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-230",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        138
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-233",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        139
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-236",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        140
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-239",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        141
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-242",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        142
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-245",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        143
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-248",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        144
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-251",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        145
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-254",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        146
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-257",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        147
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-260",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        148
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-263",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        149
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-266",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        150
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-269",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        151
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-272",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        152
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-275",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        153
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-278",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        154
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-281",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        155
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-284",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        156
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-287",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        157
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-290",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        158
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-293",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        159
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-296",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        160
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-299",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        161
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-302",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        162
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-305",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        163
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-308",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        164
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-311",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        165
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-314",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        166
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-317",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        167
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-320",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        168
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-323",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        169
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-326",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        170
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-329",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        171
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-332",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        172
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-335",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        173
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-338",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        174
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-341",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        175
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-344",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        176
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-347",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        177
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-350",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        178
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-353",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        179
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-356",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        180
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-359",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        181
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-362",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        182
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-365",
                        0
                    ],
                    "destination": [
                        "obj-366",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-1",
                        5
                    ],
                    "destination": [
                        "obj-369",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-366",
                        1
                    ],
                    "destination": [
                        "obj-367",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-366",
                        0
                    ],
                    "destination": [
                        "obj-368",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-368",
                        0
                    ],
                    "destination": [
                        "obj-363",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-369",
                        0
                    ],
                    "destination": [
                        "obj-370",
                        0
                    ],
                    "order": 0
                }
            },
            {
                "patchline": {
                    "source": [
                        "obj-370",
                        0
                    ],
                    "destination": [
                        "obj-364",
                        0
                    ],
                    "order": 0
                }
            }
        ],
        "dependency_cache": [],
        "autosave": 0
    }
}