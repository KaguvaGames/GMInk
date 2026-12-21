// Kinds that are turned into each other, and those that can not be
LIST col = red, (green), blue
VAR s = "abc"
VAR n = 7
VAR f = 2.5
VAR b = true
VAR d = -> k0
-> k0
=== k0
kinds
-> DONE
=== k1
s + s: {s + s}
-> END
=== k2
s + n: {s + n}
-> END
=== k3
s + f: {s + f}
-> END
=== k4
s + b: {s + b}
-> END
=== k5
s + col: {s + col}
-> END
=== k6
s + d: {s + d}
-> END
=== k7
s + "7": {s + "7"}
-> END
=== k8
s + "": {s + ""}
-> END
=== k9
s == s: {s == s}
-> END
=== k10
s == n: {s == n}
-> END
=== k11
s == f: {s == f}
-> END
=== k12
s == b: {s == b}
-> END
=== k13
s == col: {s == col}
-> END
=== k14
s == d: {s == d}
-> END
=== k15
s == "7": {s == "7"}
-> END
=== k16
s == "": {s == ""}
-> END
=== k17
s != s: {s != s}
-> END
=== k18
s != n: {s != n}
-> END
=== k19
s != f: {s != f}
-> END
=== k20
s != b: {s != b}
-> END
=== k21
s != col: {s != col}
-> END
=== k22
s != d: {s != d}
-> END
=== k23
s != "7": {s != "7"}
-> END
=== k24
s != "": {s != ""}
-> END
=== k25
s and s: {s && s}
-> END
=== k26
s and n: {s && n}
-> END
=== k27
s and f: {s && f}
-> END
=== k28
s and b: {s && b}
-> END
=== k29
s and col: {s && col}
-> END
=== k30
s and d: {s && d}
-> END
=== k31
s and "7": {s && "7"}
-> END
=== k32
s and "": {s && ""}
-> END
=== k33
s < s: {s < s}
-> END
=== k34
s < n: {s < n}
-> END
=== k35
s < f: {s < f}
-> END
=== k36
s < b: {s < b}
-> END
=== k37
s < col: {s < col}
-> END
=== k38
s < d: {s < d}
-> END
=== k39
s < "7": {s < "7"}
-> END
=== k40
s < "": {s < ""}
-> END
=== k41
s - s: {s - s}
-> END
=== k42
s - n: {s - n}
-> END
=== k43
s - f: {s - f}
-> END
=== k44
s - b: {s - b}
-> END
=== k45
s - col: {s - col}
-> END
=== k46
s - d: {s - d}
-> END
=== k47
s - "7": {s - "7"}
-> END
=== k48
s - "": {s - ""}
-> END
=== k49
s * s: {s * s}
-> END
=== k50
s * n: {s * n}
-> END
=== k51
s * f: {s * f}
-> END
=== k52
s * b: {s * b}
-> END
=== k53
s * col: {s * col}
-> END
=== k54
s * d: {s * d}
-> END
=== k55
s * "7": {s * "7"}
-> END
=== k56
s * "": {s * ""}
-> END
=== k57
n + s: {n + s}
-> END
=== k58
n + n: {n + n}
-> END
=== k59
n + f: {n + f}
-> END
=== k60
n + b: {n + b}
-> END
=== k61
n + col: {n + col}
-> END
=== k62
n + d: {n + d}
-> END
=== k63
n + "7": {n + "7"}
-> END
=== k64
n + "": {n + ""}
-> END
=== k65
n == s: {n == s}
-> END
=== k66
n == n: {n == n}
-> END
=== k67
n == f: {n == f}
-> END
=== k68
n == b: {n == b}
-> END
=== k69
n == col: {n == col}
-> END
=== k70
n == d: {n == d}
-> END
=== k71
n == "7": {n == "7"}
-> END
=== k72
n == "": {n == ""}
-> END
=== k73
n != s: {n != s}
-> END
=== k74
n != n: {n != n}
-> END
=== k75
n != f: {n != f}
-> END
=== k76
n != b: {n != b}
-> END
=== k77
n != col: {n != col}
-> END
=== k78
n != d: {n != d}
-> END
=== k79
n != "7": {n != "7"}
-> END
=== k80
n != "": {n != ""}
-> END
=== k81
n and s: {n && s}
-> END
=== k82
n and n: {n && n}
-> END
=== k83
n and f: {n && f}
-> END
=== k84
n and b: {n && b}
-> END
=== k85
n and col: {n && col}
-> END
=== k86
n and d: {n && d}
-> END
=== k87
n and "7": {n && "7"}
-> END
=== k88
n and "": {n && ""}
-> END
=== k89
n < s: {n < s}
-> END
=== k90
n < n: {n < n}
-> END
=== k91
n < f: {n < f}
-> END
=== k92
n < b: {n < b}
-> END
=== k93
n < col: {n < col}
-> END
=== k94
n < d: {n < d}
-> END
=== k95
n < "7": {n < "7"}
-> END
=== k96
n < "": {n < ""}
-> END
=== k97
n - s: {n - s}
-> END
=== k98
n - n: {n - n}
-> END
=== k99
n - f: {n - f}
-> END
=== k100
n - b: {n - b}
-> END
=== k101
n - col: {n - col}
-> END
=== k102
n - d: {n - d}
-> END
=== k103
n - "7": {n - "7"}
-> END
=== k104
n - "": {n - ""}
-> END
=== k105
n * s: {n * s}
-> END
=== k106
n * n: {n * n}
-> END
=== k107
n * f: {n * f}
-> END
=== k108
n * b: {n * b}
-> END
=== k109
n * col: {n * col}
-> END
=== k110
n * d: {n * d}
-> END
=== k111
n * "7": {n * "7"}
-> END
=== k112
n * "": {n * ""}
-> END
=== k113
f + s: {f + s}
-> END
=== k114
f + n: {f + n}
-> END
=== k115
f + f: {f + f}
-> END
=== k116
f + b: {f + b}
-> END
=== k117
f + col: {f + col}
-> END
=== k118
f + d: {f + d}
-> END
=== k119
f + "7": {f + "7"}
-> END
=== k120
f + "": {f + ""}
-> END
=== k121
f == s: {f == s}
-> END
=== k122
f == n: {f == n}
-> END
=== k123
f == f: {f == f}
-> END
=== k124
f == b: {f == b}
-> END
=== k125
f == col: {f == col}
-> END
=== k126
f == d: {f == d}
-> END
=== k127
f == "7": {f == "7"}
-> END
=== k128
f == "": {f == ""}
-> END
=== k129
f != s: {f != s}
-> END
=== k130
f != n: {f != n}
-> END
=== k131
f != f: {f != f}
-> END
=== k132
f != b: {f != b}
-> END
=== k133
f != col: {f != col}
-> END
=== k134
f != d: {f != d}
-> END
=== k135
f != "7": {f != "7"}
-> END
=== k136
f != "": {f != ""}
-> END
=== k137
f and s: {f && s}
-> END
=== k138
f and n: {f && n}
-> END
=== k139
f and f: {f && f}
-> END
=== k140
f and b: {f && b}
-> END
=== k141
f and col: {f && col}
-> END
=== k142
f and d: {f && d}
-> END
=== k143
f and "7": {f && "7"}
-> END
=== k144
f and "": {f && ""}
-> END
=== k145
f < s: {f < s}
-> END
=== k146
f < n: {f < n}
-> END
=== k147
f < f: {f < f}
-> END
=== k148
f < b: {f < b}
-> END
=== k149
f < col: {f < col}
-> END
=== k150
f < d: {f < d}
-> END
=== k151
f < "7": {f < "7"}
-> END
=== k152
f < "": {f < ""}
-> END
=== k153
f - s: {f - s}
-> END
=== k154
f - n: {f - n}
-> END
=== k155
f - f: {f - f}
-> END
=== k156
f - b: {f - b}
-> END
=== k157
f - col: {f - col}
-> END
=== k158
f - d: {f - d}
-> END
=== k159
f - "7": {f - "7"}
-> END
=== k160
f - "": {f - ""}
-> END
=== k161
f * s: {f * s}
-> END
=== k162
f * n: {f * n}
-> END
=== k163
f * f: {f * f}
-> END
=== k164
f * b: {f * b}
-> END
=== k165
f * col: {f * col}
-> END
=== k166
f * d: {f * d}
-> END
=== k167
f * "7": {f * "7"}
-> END
=== k168
f * "": {f * ""}
-> END
=== k169
b + s: {b + s}
-> END
=== k170
b + n: {b + n}
-> END
=== k171
b + f: {b + f}
-> END
=== k172
b + b: {b + b}
-> END
=== k173
b + col: {b + col}
-> END
=== k174
b + d: {b + d}
-> END
=== k175
b + "7": {b + "7"}
-> END
=== k176
b + "": {b + ""}
-> END
=== k177
b == s: {b == s}
-> END
=== k178
b == n: {b == n}
-> END
=== k179
b == f: {b == f}
-> END
=== k180
b == b: {b == b}
-> END
=== k181
b == col: {b == col}
-> END
=== k182
b == d: {b == d}
-> END
=== k183
b == "7": {b == "7"}
-> END
=== k184
b == "": {b == ""}
-> END
=== k185
b != s: {b != s}
-> END
=== k186
b != n: {b != n}
-> END
=== k187
b != f: {b != f}
-> END
=== k188
b != b: {b != b}
-> END
=== k189
b != col: {b != col}
-> END
=== k190
b != d: {b != d}
-> END
=== k191
b != "7": {b != "7"}
-> END
=== k192
b != "": {b != ""}
-> END
=== k193
b and s: {b && s}
-> END
=== k194
b and n: {b && n}
-> END
=== k195
b and f: {b && f}
-> END
=== k196
b and b: {b && b}
-> END
=== k197
b and col: {b && col}
-> END
=== k198
b and d: {b && d}
-> END
=== k199
b and "7": {b && "7"}
-> END
=== k200
b and "": {b && ""}
-> END
=== k201
b < s: {b < s}
-> END
=== k202
b < n: {b < n}
-> END
=== k203
b < f: {b < f}
-> END
=== k204
b < b: {b < b}
-> END
=== k205
b < col: {b < col}
-> END
=== k206
b < d: {b < d}
-> END
=== k207
b < "7": {b < "7"}
-> END
=== k208
b < "": {b < ""}
-> END
=== k209
b - s: {b - s}
-> END
=== k210
b - n: {b - n}
-> END
=== k211
b - f: {b - f}
-> END
=== k212
b - b: {b - b}
-> END
=== k213
b - col: {b - col}
-> END
=== k214
b - d: {b - d}
-> END
=== k215
b - "7": {b - "7"}
-> END
=== k216
b - "": {b - ""}
-> END
=== k217
b * s: {b * s}
-> END
=== k218
b * n: {b * n}
-> END
=== k219
b * f: {b * f}
-> END
=== k220
b * b: {b * b}
-> END
=== k221
b * col: {b * col}
-> END
=== k222
b * d: {b * d}
-> END
=== k223
b * "7": {b * "7"}
-> END
=== k224
b * "": {b * ""}
-> END
=== k225
col + s: {col + s}
-> END
=== k226
col + n: {col + n}
-> END
=== k227
col + f: {col + f}
-> END
=== k228
col + b: {col + b}
-> END
=== k229
col + col: {col + col}
-> END
=== k230
col + d: {col + d}
-> END
=== k231
col + "7": {col + "7"}
-> END
=== k232
col + "": {col + ""}
-> END
=== k233
col == s: {col == s}
-> END
=== k234
col == n: {col == n}
-> END
=== k235
col == f: {col == f}
-> END
=== k236
col == b: {col == b}
-> END
=== k237
col == col: {col == col}
-> END
=== k238
col == d: {col == d}
-> END
=== k239
col == "7": {col == "7"}
-> END
=== k240
col == "": {col == ""}
-> END
=== k241
col != s: {col != s}
-> END
=== k242
col != n: {col != n}
-> END
=== k243
col != f: {col != f}
-> END
=== k244
col != b: {col != b}
-> END
=== k245
col != col: {col != col}
-> END
=== k246
col != d: {col != d}
-> END
=== k247
col != "7": {col != "7"}
-> END
=== k248
col != "": {col != ""}
-> END
=== k249
col and s: {col && s}
-> END
=== k250
col and n: {col && n}
-> END
=== k251
col and f: {col && f}
-> END
=== k252
col and b: {col && b}
-> END
=== k253
col and col: {col && col}
-> END
=== k254
col and d: {col && d}
-> END
=== k255
col and "7": {col && "7"}
-> END
=== k256
col and "": {col && ""}
-> END
=== k257
col < s: {col < s}
-> END
=== k258
col < n: {col < n}
-> END
=== k259
col < f: {col < f}
-> END
=== k260
col < b: {col < b}
-> END
=== k261
col < col: {col < col}
-> END
=== k262
col < d: {col < d}
-> END
=== k263
col < "7": {col < "7"}
-> END
=== k264
col < "": {col < ""}
-> END
=== k265
col - s: {col - s}
-> END
=== k266
col - n: {col - n}
-> END
=== k267
col - f: {col - f}
-> END
=== k268
col - b: {col - b}
-> END
=== k269
col - col: {col - col}
-> END
=== k270
col - d: {col - d}
-> END
=== k271
col - "7": {col - "7"}
-> END
=== k272
col - "": {col - ""}
-> END
=== k273
col * s: {col * s}
-> END
=== k274
col * n: {col * n}
-> END
=== k275
col * f: {col * f}
-> END
=== k276
col * b: {col * b}
-> END
=== k277
col * col: {col * col}
-> END
=== k278
col * d: {col * d}
-> END
=== k279
col * "7": {col * "7"}
-> END
=== k280
col * "": {col * ""}
-> END
=== k281
d + s: {d + s}
-> END
=== k282
d + n: {d + n}
-> END
=== k283
d + f: {d + f}
-> END
=== k284
d + b: {d + b}
-> END
=== k285
d + col: {d + col}
-> END
=== k286
d + d: {d + d}
-> END
=== k287
d + "7": {d + "7"}
-> END
=== k288
d + "": {d + ""}
-> END
=== k289
d == s: {d == s}
-> END
=== k290
d == n: {d == n}
-> END
=== k291
d == f: {d == f}
-> END
=== k292
d == b: {d == b}
-> END
=== k293
d == col: {d == col}
-> END
=== k294
d == d: {d == d}
-> END
=== k295
d == "7": {d == "7"}
-> END
=== k296
d == "": {d == ""}
-> END
=== k297
d != s: {d != s}
-> END
=== k298
d != n: {d != n}
-> END
=== k299
d != f: {d != f}
-> END
=== k300
d != b: {d != b}
-> END
=== k301
d != col: {d != col}
-> END
=== k302
d != d: {d != d}
-> END
=== k303
d != "7": {d != "7"}
-> END
=== k304
d != "": {d != ""}
-> END
=== k305
d and s: {d && s}
-> END
=== k306
d and n: {d && n}
-> END
=== k307
d and f: {d && f}
-> END
=== k308
d and b: {d && b}
-> END
=== k309
d and col: {d && col}
-> END
=== k310
d and d: {d && d}
-> END
=== k311
d and "7": {d && "7"}
-> END
=== k312
d and "": {d && ""}
-> END
=== k313
d < s: {d < s}
-> END
=== k314
d < n: {d < n}
-> END
=== k315
d < f: {d < f}
-> END
=== k316
d < b: {d < b}
-> END
=== k317
d < col: {d < col}
-> END
=== k318
d < d: {d < d}
-> END
=== k319
d < "7": {d < "7"}
-> END
=== k320
d < "": {d < ""}
-> END
=== k321
d - s: {d - s}
-> END
=== k322
d - n: {d - n}
-> END
=== k323
d - f: {d - f}
-> END
=== k324
d - b: {d - b}
-> END
=== k325
d - col: {d - col}
-> END
=== k326
d - d: {d - d}
-> END
=== k327
d - "7": {d - "7"}
-> END
=== k328
d - "": {d - ""}
-> END
=== k329
d * s: {d * s}
-> END
=== k330
d * n: {d * n}
-> END
=== k331
d * f: {d * f}
-> END
=== k332
d * b: {d * b}
-> END
=== k333
d * col: {d * col}
-> END
=== k334
d * d: {d * d}
-> END
=== k335
d * "7": {d * "7"}
-> END
=== k336
d * "": {d * ""}
-> END
=== k337
!s: {!s}
-> END
=== k338
!n: {!n}
-> END
=== k339
!f: {!f}
-> END
=== k340
!b: {!b}
-> END
=== k341
!col: {!col}
-> END
=== k342
-s: {-s}
-> END
=== k343
-n: {-n}
-> END
=== k344
-f: {-f}
-> END
=== k345
-b: {-b}
-> END
=== k346
n ? s: {n ? s}
-> END
=== k347
s ? "b": {s ? "b"}
-> END
=== k348
s !? "z": {s !? "z"}
-> END
=== k349
"" == "": {"" == ""}
-> END
=== k350
s ? "": {s ? ""}
-> END
