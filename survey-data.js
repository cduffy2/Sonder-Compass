// Survey content, shared by the survey (index.html) and the results page (results/index.html).
// Scale answers are stored on a 1 to 7 scale: 1 = fully the left statement, 7 = fully the right.
// axis/map place each scale on the scenario map: x = whose identity leads, y = pooled vs own work.
(function () {
const DIMS = [
  { id: 'd1', axis: 'x', name: 'Identity and brand', q: 'How would you like to present yourself to clients?', l: 'As part of the Sonder team, under one Sonder brand with one shared pitch', r: 'As an independent expert, backed by Sonder' },
  { id: 'd2', axis: 'x', name: 'Offering', q: 'What do we offer?', l: '3 to 4 defined service lines', r: 'Whatever members bring' },
  { id: 'd3', axis: 'x', name: 'Way of working', q: 'How should Sonder members work?', l: 'Unified Sonder values and training', r: "Each member's own style and practice" },
  { id: 'd9', axis: 'x', name: 'Community form', q: 'How do we come together?', l: 'One community, one rhythm', r: 'Hubs or circles with their own rhythm' },
  { id: 't1', axis: 'x', name: 'Thought leadership', q: 'Whose voice does the world hear?', l: 'Sonder speaks with one voice: shared field insights and lessons learned', r: 'Members build their own profiles, and Sonder amplifies them' },
  { id: 'd8', axis: 'x', name: 'Decision-making', q: 'How should decisions be made?', l: 'Board and lead team decide', r: 'Circles and hubs decide their own matters' },
  { id: 'd4', axis: 'y', name: 'Business development', q: 'How should business development be organised?', l: 'Sonder coordinates and funds it', r: 'Members drive it themselves and are rewarded for the work they bring in' },
  { id: 'p1', axis: 'y', name: 'Profit', q: 'If Sonder makes a profit, what should happen to it?', l: 'It stays in Sonder for shared purposes, such as business development, learning and a reserve', r: 'It is paid out to members as a yearly dividend' },
  { id: 'e1', axis: 'y', name: 'Equality or equity', q: 'How should the benefits of being part of Sonder be shared?', l: 'Equally: everyone gets the same, whatever they put in', r: 'Fairly to each: what people get back reflects what they put in' },
  { id: 'w1', axis: 'w', name: 'Work preference', q: 'How do you want to deliver your work?', l: 'I want to collaborate with others', r: 'I can deliver work on my own' },
  { id: 'w2', axis: 'w', name: 'Type of work', q: 'What kind of work do you want to do?', l: 'I want to work multidisciplinarily', r: 'I want to work in my area of expertise' },
  { id: 'w3', axis: 'w', map: ['x', 'y'], name: 'Role', q: 'How do you want to be set up?', l: 'I want to work within a team or leadership structure', r: 'I want to work autonomously' },
  { id: 'w4', axis: 'w', map: ['y'], name: 'Involvement', q: 'What place would you like Sonder to have in your working life?', l: 'My main professional home', r: 'One of several places I work' },
  { id: 'w5', axis: 'w', name: 'Where my team is', q: 'Who would you like to build project teams with?', l: 'People close to me, in my region or time zone, so we can also meet in person', r: 'Anyone, wherever they are: working remotely across time zones works well for me' },
  { id: 'b0', axis: 'b', name: 'What I need Sonder for', q: 'What do you most need from Sonder?', l: 'A sense of community and belonging', r: 'Access to work opportunities' },
  { id: 'b1', axis: 'b', name: 'What we share', q: 'What should hold Sonder together?', l: 'A shared mission, such as health equity', r: 'A shared craft or discipline' },
  { id: 'b2', axis: 'b', name: 'How we belong', q: 'What makes you feel part of Sonder?', l: 'Working together on shared projects', r: 'Shared values and purpose, even when we work apart' },
  { id: 'b3', axis: 'b', name: 'Who membership is for', q: 'Who should be a member of Sonder?', l: 'A mix of seniorities, with room to grow and learn from each other', r: 'Senior consultants who can work independently' }
];
const PTS = [{ v: 1, t: 'Fully', side: 'l' }, { v: 3, t: 'Mostly', side: 'l' }, { v: 5, t: 'Mostly', side: 'r' }, { v: 7, t: 'Fully', side: 'r' }];
const MULTI = {
  needs: [
    { id: 'mentorship', t: 'Mentorship and advice' },
    { id: 'methods', t: 'Learning methods and processes from others' },
    { id: 'emotional', t: 'Emotional support' },
    { id: 'confidence', t: 'Encouragement and confidence' },
    { id: 'challenge', t: 'Challenging my own perspectives and assumptions' },
    { id: 'collaboration', t: 'Collaboration' },
    { id: 'bdshare', t: 'Sharing business development opportunities' }
  ],
  offers: [
    { id: 'expertise', t: 'Share my own expertise and experiences' },
    { id: 'help', t: 'Help others succeed' },
    { id: 'influence', t: 'Have an influence on how things are done collectively' },
    { id: 'difference', t: 'Feel that my contribution makes a difference to others' },
    { id: 'bdshare', t: 'Share business opportunities with others' }
  ]
};
const BUCKETS = [
  { id: 'bd', name: 'Getting work', desc: 'Bid writing, member profiles, rewards for bringing in work', color: 'var(--b1)' },
  { id: 'cl', name: 'Community and learning', desc: 'Circles, learning sessions, meeting in person now and then', color: 'var(--b2)' },
  { id: 'ss', name: 'Shared services', desc: 'Finance and operations, contracting, admin support', color: 'var(--b3)' },
  { id: 'tl', name: 'Thought leadership', desc: 'Field insights, lessons learned, publications', color: 'var(--b4)' },
  { id: 'fi', name: 'Financial incentives', desc: 'Dividends paid back to members based on their contributions to Sonder', color: 'var(--b5)' }
];

const GROUPS = [
  ['How Sonder shows up', ['d1', 'd2', 't1']],
  ['How we work and decide', ['d3', 'd9', 'd8']],
  ['Work and money', ['d4', 'p1', 'e1']],
  ['How I want to work', ['w1', 'w2', 'w3', 'w4', 'w5']],
  ['Sense of belonging', ['b0', 'b1', 'b2', 'b3']]
];

window.SURVEY = { DIMS, PTS, MULTI, BUCKETS, GROUPS };
})();
