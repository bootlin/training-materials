#import "@local/bootlin:0.1.0": *

#import "/typst/local/common.typ": *

#show: bootlin-theme

= Yocto Project and core layers overview

== The Yocto Project overview
<the-yocto-project-overview>

=== About

- The Yocto Project is an open source collaboration project to build
  custom embedded Linux-based systems.

- Its build system is based on OpenEmbedded.

  - Bitbake and the recipes concept were created around 2003.
  - OpenEmbedded Technical Steering Committee (TSC) was created in 2008.

- Poky started as a fork of OpenEmbedded, maintained by OpenedHand, and its
  core components later became openembedded-core.

- The Yocto Project was launched by the Linux Foundation in 2010:

  - It remains managed by one of its fellows: Richard Purdie.
  - The Yocto Project Technical Steering Committee was created in 2019.

- #link("https://docs.yoctoproject.org/dev/governance/history.html")

=== Yocto: principle

#align(center, [#image("yocto-principle.svg", width: 100%)])

#v(1em)

- Yocto always builds binary packages (a "distribution")

- The final root filesystem is generated from the package feed

- The
  #link(
    "https://docs.yoctoproject.org/_images/yp-flow-diagram.svg",
  )[big picture]
  is way more complex

=== Lexicon: `bitbake`

In Yocto / OpenEmbedded, the _build engine_ is implemented by the `bitbake` program

- `bitbake` is a task scheduler, like `make`

- `bitbake` parses text files to know what it has to build and how

- It is written in Python (need Python 3 on the development host)

=== Lexicon: recipes

#table(
  columns: (60%, 40%),
  stroke: none,
  gutter: 15pt,
  [


    - The main kind of text file parsed by `bitbake` is _recipes_, each
      describing a specific software component

    - Each _Recipe_ describes how to fetch and build a software
      component: e.g. a program, a library or an image

    - They have a specific syntax

    - `bitbake` can be asked to build any recipe, building all its
      dependencies automatically beforehand

  ],
  [

    #align(center, [#image("recipe-dependencies.svg", width: 90%)])

  ],
)

=== Lexicon: tasks

#table(
  columns: (60%, 40%),
  stroke: none,
  gutter: 15pt,
  [

    - The build process implemented by a recipe is split in several
      _tasks_

    - Each task performs a specific step in the build

    - Examples: fetch, configure, compile, package

    - Tasks can depend on other tasks (including on tasks of other recipes)

  ],
  [

    #align(center, [#image("recipe-dependencies-tasks.svg", width: 100%)])

  ],
)

=== Lexicon: metadata and layers

- The input to `bitbake` is collectively called _metadata_

- Metadata includes _configuration files_, _recipes_,
  _classes_ and _include files_

- Metadata is organized in _layers_, which can be composed to get
  various components

  - A layer is a set of recipes, configurations files and classes
    matching a common purpose

    - For Texas Instruments board support, the _meta-ti-bsp_ layer
      is used

  - Multiple layers are used for a project, depending on the needs

- _openembedded-core_ is the core layer

  - All other layers are built on top of openembedded-core

  - It supports the ARM, MIPS (32 and 64 bits), PowerPC, RISC-V and x86
    (32 and 64 bits) architectures

  - It supports QEMU emulated machines for these architectures

=== Lexicon: Poky

- The word _Poky_ has several meanings

- poky is the _reference distro_ provided by the Yocto Project

- meta-poky is the layer providing the poky reference distribution

- Up to the Walnascar (5.2) release, Poky was a git repository that was
  assembled from other git repositories: bitbake, openembedded-core, yocto-docs
  and meta-yocto

=== The Yocto Project lexicon

#align(center, [#image("yocto-project-overview.svg", height: 90%)])

=== The Yocto Project lexicon

- The Yocto Project is *not used as* a finite set of layers and
  tools.

- Instead, it provides a *common base* of tools and layers on top
  of which custom and specific layers are added, depending on your
  target.

=== Example of a Yocto Project based BSP

- To build images for a BeagleBone Black, we need:

  - The Yocto core layers, containing all common recipes and tools.

  - The _meta-ti-bsp_ layer, a set of Texas Instruments specific
    recipes.

- All modifications are made in your own layer. Editing openembedded-core or
  any other third-party layer is a *no-go*!

- We will set up this environment in the lab.

== The Yocto core layers overview
<the-poky-reference-system-overview>

=== Getting the Poky reference system (up to Walnascar)

All official projects part of the Yocto Project are available at
#link("https://git.openembedded.org/") and
#link("https://git.yoctoproject.org/")

- To download the Poky reference system: \
  `git clone -b scarthgap https://git.yoctoproject.org/git/poky`

- A new version is released every 6 months, and maintained for 7 months

- *LTS* versions are maintained for 4 years, and announced before
  their release.

- Each release has a codename such as `kirkstone` or `scarthgap`,
  corresponding to a release number.

  - A summary can be found at
    #link("https://www.yoctoproject.org/development/releases/")

=== Poky

#align(center, [#image("yocto-overview-poky.svg", height: 90%)])

=== Poky source tree

#grid(
  columns: 2,
  inset: (x: 0.5em, y: 0.5em),
  [#text(0.8em)[*bitbake\/*]],
  [Holds all scripts used by the `bitbake` command. Usually matches the stable release of the BitBake project.],

  [#text(0.8em)[*documentation\/*]],
  [All documentation sources for the Yocto Project documentation. Can be used to generate nice PDFs.],

  [#text(0.8em)[*meta\/*]], [Contains the OpenEmbedded-Core metadata.],
  [#text(0.8em)[*meta-skeleton\/*]],
  [Contains template recipes for BSP and kernel development.],

  [#text(0.8em)[*meta-poky\/*]],
  [Holds the configuration for the Poky reference distribution.],

  [#text(0.8em)[*meta-yocto-bsp\/*]],
  [ Configuration for the Yocto Project reference hardware board support package.],

  [#text(0.8em)[*LICENSE*]],
  [ The license under which Poky is distributed (a mix of GPLv2 and MIT).],

  [#text(0.8em)[*oe-init-build-env*]],
  [ Script to set up the OpenEmbedded build environment. It will create the build directory.],

  [#text(0.8em)[*scripts\/*]],
  [ Contains scripts used to set up the environment, development tools, and tools to flash the generated images on the target.],
)

=== Getting the Yocto reference layers (starting from Whinlatter)

- The assembled poky git repository was deprecated with the Whinlatter (5.3)
  release.

- All source code is still the same but needs to be assembled from separate
  gits:

  - Either manually:
  `git clone https://git.openembedded.org/bitbake -b yocto-6.0` \
  `git clone https://git.openembedded.org/openembedded-core -b yocto-6.0` \
  `git clone https://git.yoctoproject.org/meta-yocto -b yocto-6.0` \

  - Or using the new
    #link(
      "https://docs.yoctoproject.org/bitbake/next/bitbake-user-manual/bitbake-user-manual-environment-setup.html",
    )[bitbake-setup]
    utility.

- Everything else stays the same.

// @typstyle off
#align(center,
  block(
    fill: luma(240),
    inset: 18pt,
    radius: 8pt,
  )[
    #align(left,[
      #set text(font: "DejaVu Sans Mono", size: 16pt)
      #text("poky/")#text("bitbake/", fill: orange) #text("               bitbake/", fill: orange)

      #text("poky/")#text("meta/", fill: blue)   #text("                  openembedded-core/")#text("meta/", fill: blue)

      #text("poky/")#text("oe-init-build-env", fill: blue)   #text("  →   openembedded-core/")#text("oe-init-build-env", fill: blue)

      #text("poky/")#text("meta-poky/", fill: purple) #text("             meta-yocto/")#text("meta-poky/", fill: purple)

      #text("poky/")#text("meta-yocto-bsp/", fill: purple) #text("        meta-yocto/")#text("meta-yocto-bsp/", fill: purple)
    ])
  ]
)


=== Getting the Yocto reference layers (starting from Whinlatter)

#align(center, [#image("../yocto-layer/yocto-core-layers.svg", height: 90%)])

=== Yocto core layers source tree

#grid(
  columns: 2,
  inset: (x: 0.5em, y: 0.5em),
  [#text(0.8em)[*bitbake\/*]],
  [Holds all scripts used by the `bitbake` command. Usually matches the stable release of the BitBake project.],

  [#text(0.8em)[*openembedded-core\/meta\/*]],
  [Contains the OpenEmbedded-Core metadata.],

  [#text(0.8em)[*openembedded-core\/meta-skeleton\/*]],
  [Contains template recipes for BSP and kernel development.],

  [#text(0.8em)[*openembedded-core\/LICENSE*]],
  [ The license under which openembedded-core is distributed (a mix of GPLv2 and MIT).],

  [#text(0.8em)[*openembedded-core\/oe-init-build-env*]],
  [ Script to set up the OpenEmbedded build environment. It will create the build directory.],

  [#text(0.8em)[*openembedded-core\/scripts\/*]],
  [ Contains scripts used to set up the environment, development tools, and tools to flash the generated images on the target.],

  [#text(0.8em)[*meta-yocto\/meta-poky\/*]],
  [Holds the configuration for the Poky reference distribution.],

  [#text(0.8em)[*meta-yocto\/meta-yocto-bsp\/*]],
  [ Configuration for the Yocto Project reference hardware board support package.],
)

=== Documentation

- Documentation for the current sources, compiled as a "mega manual",
  is available at:
  #link("https://docs.yoctoproject.org/singleindex.html")

- Variables in particular are described in the variable glossary: \
  #link("https://docs.yoctoproject.org/genindex.html")
