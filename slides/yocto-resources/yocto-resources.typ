#import "@local/bootlin:0.1.0": *

#import "/typst/local/common.typ": *

#show: bootlin-theme

= Yocto Project Resources

=== Yocto Project documentation

- #link("https://docs.yoctoproject.org/")

- #link("https://layers.openembedded.org/")

==== Contributing

- Friendly community to newcomers of the project

- Mailing list based upstreaming workflow: \
  #link("https://docs.yoctoproject.org/contributor-guide")

- Ask questions and help people on IRC: \
  #link(
    "https://web.libera.chat/?channels=#yocto",
  )[https://web.libera.chat/?channels=#yocto]

- Try to solve #link("https://bugzilla.yoctoproject.org/buglist.cgi?f0=product&f1=component&f2=OP&f3=status_whiteboard&f4=assigned_to&include_fields=id%2Csummary%2Cproduct%2Cstatus%2Ctarget_milestone%2Cassigned_to&j2=OR&list_id=665289&o0=notregexp&o1=notregexp&o3=allwords&o4=equals&resolution=---&v0=%5E%28opkg%7CSecurity%20Response%20Tool%7CToaster%7CYocto%20Project%20Compatible%7CWic%29%24&v1=%5E%28meta-security%29%24&v3=NEWCOMER&v4=newcomer%40yoctoproject.org")[newcomer bugs reported on the official Bugzilla]

=== Useful Reading

#table(
  columns: (70%, 30%),
  stroke: none,
  gutter: 15pt,
  [

    Embedded Linux Development Using Yocto Project - Third Edition,
    April 2023

    - #link(
        "https://www.packtpub.com/en-us/product/embedded-linux-development-using-yocto-project-9781804615065",
      )

    - By Daiane Angolini and Otavio Salvador

    - From basic to advanced usage, helps writing better, more flexible
      recipes. A good reference to jumpstart your Yocto Project development.

  ],
  [

    #align(center, [#image("ELDYP.jpg", width: 100%)])

  ],
)
