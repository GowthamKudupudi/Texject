<h1>
<img src="img/Texject.svg" style="height:9mm" align="absmiddle"/> |
Texject&nbsp; <a href="https://github.com/GowthamKudupudi/Texject">
<img src="img/github.svg" style="height:10mm" align="absmiddle"/></a>
</h1>

**It's not just a fast C++ JSON parser!**

With its intuitive C++ subscript operator, Texject goes beyond JSON to provide an extensible data language and C++ framework for structured data, making it
easy to read, access, modify and persist data.

The name Texject is coined from "text object".

Texjects are JSON-like data files with extensions such as `.txj`, `.obj.txj`, `.arr.txj`, `.set.txj`, `.oob.txj`, `.num.txj`, `.str.txj`, and more.

- `example.txj`:
```
{
	firstName: "John",
	lastName: "Doe"
}
```
- this can also be written into the file `example.obj.txj` as:
```
firstName: "John",
lastName: "Doe"
```
- supported containers:
  - `obj`: Object, order of key value pairs not preserver, enclosure: `[]`
  - `oob`: OrderedOBject, order of pairs is preserverd, enclosure: `{}`
  - `arr`: Array, simple array of Texjects, enclosure: `[]`
  - `set`: Set, duplicate members are discarded, enclosure: `{}`
- Baic types: numbers, strings, boolean, binary, xml, time stamps.
- When serialized to JSON, maximum compaible features are put into JSON and
  remaining that can not be JSONed are cleanly discarded.
- **Its fast, lite and thread safe!**

## Parsing simple json:
- simple.json:
```JSON
{"employees": [
	{"firstName": "John", "lastName": "Doe"}, 
	{"firstName": "Anna", "lastName": "Smith"},
	{"firstName": "Peter", "lastName": "Jones"}
 ],
 "employeeCount": 3,
 "arePermanent": true
}
```
- C++:
```C++
#include <Texject.h>

int main () {
	Txj_ comp("file://tests/data/simple.json");
	Txj_& employees= comp["employees"];
	Txj_& Emp1= employees[0];
	cout<< "Employee 1: "<< Emp1["firstName"]<< " "<< Emp1["lastName"]<< endl;
	return 0;
}
```
- Output:
```
Employee 1: John Doe
```
### Print back in JSON
- C++:
```C++
//1st argument should be given 'true' for JSON string else it gives Texject
string Emp2= employees[1].stringify(true);
cout<< "Employee 2: "<< Emp2<< endl;
```
- Output:
```
Employee 2: {"firstName":"Anna","lastName":"Smith"}
```
### Pretty print JSON
```C++
string Emp3= employees[2].prettyString(true);
cout<< "Employee 3: "<< Emp3<< endl;
```
- Output:
```
Employee 3: {
	"firstName": "Peter",
	"lastName": "Jones"
}
```
### Modify and save it
- C++:
```C++
// adding new employee if employeeCount is 3 and update employee count
if ((int)comp["employeeCount"]==3) {
	employees[employees.size].init(
		"{firstName: \"Gowtham\", lastName: \"Kudupdui\"}");
	comp["employeeCount"]= employees.size;
}
// save the modified `comp` texject to its file
comp.save();
```
- `./tests/data/simple.json`:
```JSON
{
	"employees": [
		{"firstName": "John", "lastName": "Doe"}, 
		{"firstName": "Anna", "lastName": "Smith"},
		{"firstName": "Peter", "lastName": "Jones"},
		{"firstName": "Gowtham", "lastName": "Kudupudi"}
	],
	"employeeCount": 4,
	"arePermanent": true
}
```

## The Texject:
- `Employee.oob.txj`:
```txj
name: "Gowtham",
"id": 1729,
isProgrammer: true,

#comment1: "Its a table! '|' is inheritance operator",
favLang: [
	"C++", "Javascript", "lisp"
],
testScore: [[
	    8,            7,      6
], [
	    7,            8,      3
], [
	    9,            5,      8
]] | [favLang],

#comment2: "Its an oob enclosed in [] where as obj(object) is enclosed in {}",
"address": [
	"town": "KAKINADA",
	country: "Bharath"
],

"biography": "
	He made JSON with multi line string and comments are stringified only
	while saving the texject else they are dropped unless printComment argument
	is set in stringify call.
",

#comment3: "Its an obj; enclosed in {}; order not preserved",
physiology: {
	iris: "blue",
	height: "6 foot"
},

#comment4: "Its a set! Duplicates are dropped!",
sports: {"cricket", "badminton", "tt"}
```
- C++:
```CPP
Txj_ emp("file://tests/data/Employee.oob.txj");
cout<< emp["name"]<< "'s C++ test 1 score: "<< emp["testScore"][0]["C++"]<<
endl;
Txj_& test2Score= emp["testScore"][1]["C++"];
test2Score= ++(int)test2Score;
emp.save(); // saves to the file
emp["sports"][]= "tt"; //its already in set, so no effect! 
cout<< "Sports he play: "<< emp["sports"]<< endl;
```
- Output on 1st run:
```
Gowtham's C++ test 1 score: 7
Sports he play: {"cricket", "badminton", "tt"}
```
- Output on 2nd run:
```
Gowtham's C++ test 1 score: 8
Sports he play: {"cricket", "badminton", "tt"}
```
- Texject can be stringified to JSON using `.stringfy(true)` or 
  `.prettyString(true)` upon which it removes ` | [favlang]` and
  quotes all strings.

## links
- In `Employee.oob.txj`, `favLang` in `[]` after inheritane operator is a link.
- When a link is casted it casts the target.
- When a link is assigned it doesn't effect the target. To assign target via
  link, use `*favLang= <NewValue>`
- The subscript operator will return link if its a link.

## Reading, writing, deleting a Texject tree with multiple threads
- Handle the Texjects with shared pointer `TxjP_`, just use `TxjP_` in place 
  of `Txj_`.
- C++:
```
TxjP_ treePtr();
treePtr["member1"]= 1;
```
- Check the tree populator example in `tests/testUnits.cpp:test48`.
  It constructs a random tree of 100,000 objects with multiple threads
  inserting, copying, deleting objects in a `Texject` tree.

## Build and Install
```
git clone --depth=1 https://github.com/gowthamkudupudi/logger.git

# install dependencies from os package manager or from their website
# cImg: https://cimg.eu/download.html, libxml2 
git clone --depth=1 -b clang https://github.com/gowthamkudupudi/ferrybase.git

git clone --depth=1 https://github.com/gowthamkudupudi/Texject.git
cd Texject
mkdir build

cmake -G "Unix Makefiles" -DBUILD_TESTING=1 -B build

## to build for debugging
#cmake -G "Unix Makefiles" -DBUILD_TESTING=1 -D_DEBUG=1 -DCMAKE_BUILD_TYPE="Debug" -B build

make -C build -j`nproc`

# Run unit tests. If any fail, raise an issue.
./build/testUnits

# to install to /usr/local/
sudo make install
```

## Linker option
`-ltxj`

## HomePage
https://texject.ferryfair.com

<blockquote class="reddit-embed-bq" style="height:500px" data-embed-showmedia="false" data-embed-theme="dark" data-embed-showedits="false" data-embed-created="2026-12-10T10:24:10.385Z" data-embed-height="240">
<a href="https://www.reddit.com/r/cpp/comments/1yhfhfd/requesting_comments_on_texject/">Requesting comments on Texject</a><br> by
<a href="https://www.reddit.com/user/gowtham_k__/">u/gowtham_k__</a> in
<a href="https://www.reddit.com/r/cpp/">cpp</a>
</blockquote><script async="" src="https://embed.reddit.com/widgets.js" charset="UTF-8"></script>

## Donate!
If you find Texject useful and would like to support its development,
donations are greatly appreciated.

### <img src="https://www.getmonero.org/img/logo-list.svg" style="width:7mm;position:relative;bottom:-1mm"/> Monero (XMR)
[89cLTvnbX5SYpKKcHycAfYRGMZBEJ1VKQ1YorAE4gjQb4SE4XKLTomTZcwJrhdr4B5SWcDa63vJgD8HvcBeusHvZ97hUiSY](img/xmr.png)

### <img src="https://assets.nano.org/img/badge-blue.svg" style="width:7mm;position:relative;bottom:-1mm"/> Nano (XNO)
[nano_3i6jsqrbeyr35yxr1htdhkpfksz7amx77589h13waj3reaziwxrjsk75z8q7](img/xno.png)

### KeyWords
JSON,C++,fast,parser,data language,database,tables,subscript operator
